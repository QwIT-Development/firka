//! Plugin-declared collections in SQLite. Settings, grants and install state live in the
//! app's Isar database instead; only data whose shape the manifest defines is kept here.

use std::path::Path;
use std::sync::Mutex;
use std::time::{SystemTime, UNIX_EPOCH};

use rusqlite::types::{Value as SqlValue, ValueRef};
use rusqlite::{Connection, OptionalExtension, params, params_from_iter};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

use crate::bindings::firka::plugin::storage::{Op, Query};
use crate::bindings::firka::plugin::types::{HostError, Value};
use crate::manifest::{CollectionDecl, FieldDecl, FieldType};

pub type Row = Vec<(String, Value)>;

const MAX_FIND_ROWS: u32 = 1000;

pub struct Collections {
    db: Mutex<Connection>,
}

#[derive(Serialize, Deserialize, PartialEq)]
struct StoredField {
    name: String,
    kind: String,
}

impl Collections {
    pub fn open(path: &Path) -> anyhow::Result<Self> {
        let db = Connection::open(path)?;
        db.pragma_update(None, "journal_mode", "WAL")?;
        // Several isolates open the same file; wait instead of failing on a held lock
        db.busy_timeout(std::time::Duration::from_secs(5))?;
        db.execute_batch(
            "CREATE TABLE IF NOT EXISTS _collections (
                tbl TEXT PRIMARY KEY,
                plugin TEXT NOT NULL,
                collection TEXT NOT NULL,
                version INTEGER NOT NULL,
                fields TEXT NOT NULL
            )",
        )?;
        Ok(Self { db: Mutex::new(db) })
    }

    /// Creates or migrates every table the manifest declares
    pub fn ensure(&self, plugin: &str, decls: &[CollectionDecl]) -> anyhow::Result<()> {
        let mut db = self.lock()?;
        let tx = db.transaction()?;
        for decl in decls {
            ensure_one(&tx, plugin, decl)?;
        }
        tx.commit()?;
        Ok(())
    }

    /// Drops every table of an uninstalled plugin
    pub fn drop_plugin(&self, plugin: &str) -> anyhow::Result<()> {
        let mut db = self.lock()?;
        let tx = db.transaction()?;
        let tables: Vec<String> = tx
            .prepare("SELECT tbl FROM _collections WHERE plugin = ?1")?
            .query_map([plugin], |r| r.get(0))?
            .collect::<Result<_, _>>()?;
        for t in &tables {
            tx.execute_batch(&format!("DROP TABLE IF EXISTS \"{t}\""))?;
        }
        tx.execute("DELETE FROM _collections WHERE plugin = ?1", [plugin])?;
        tx.commit()?;
        Ok(())
    }

    pub fn get(
        &self,
        owner: &str,
        decl: &CollectionDecl,
        key: &str,
    ) -> Result<Option<Row>, HostError> {
        let db = self.lock().map_err(io)?;
        let sql = format!(
            "SELECT {} FROM \"{}\" WHERE _key = ?1",
            columns(decl),
            table(owner, &decl.name)
        );
        db.query_row(&sql, [key], |r| read_row(r, decl, 0))
            .optional()
            .map_err(io)
    }

    pub fn find(
        &self,
        owner: &str,
        decl: &CollectionDecl,
        q: &Query,
    ) -> Result<Vec<(String, Row)>, HostError> {
        let mut sql = format!(
            "SELECT _key, {} FROM \"{}\"",
            columns(decl),
            table(owner, &decl.name)
        );
        let mut args: Vec<SqlValue> = Vec::new();
        let mut clauses: Vec<String> = Vec::new();
        if let Some(account) = q.account_key {
            clauses.push("_account = ?".into());
            args.push(SqlValue::Integer(account));
        }
        for c in &q.conditions {
            let field = field(decl, &c.field)?;
            let col = format!("\"f_{}\"", field.name);
            let clause = match c.op {
                Op::Eq | Op::Ne | Op::Lt | Op::Le | Op::Gt | Op::Ge => {
                    args.push(to_sql(field, &c.value)?);
                    let op = match c.op {
                        Op::Eq => "=",
                        Op::Ne => "<>",
                        Op::Lt => "<",
                        Op::Le => "<=",
                        Op::Gt => ">",
                        _ => ">=",
                    };
                    format!("{col} {op} ?")
                }
                Op::Prefix => {
                    let Value::Str(prefix) = &c.value else {
                        return Err(invalid(format!("prefix on {} needs a string", field.name)));
                    };
                    let escaped = prefix
                        .replace('\\', "\\\\")
                        .replace('%', "\\%")
                        .replace('_', "\\_");
                    args.push(SqlValue::Text(format!("{escaped}%")));
                    format!("{col} LIKE ? ESCAPE '\\'")
                }
                Op::InList => {
                    let Value::Json(list) = &c.value else {
                        return Err(invalid("in-list needs a json array"));
                    };
                    let items: Vec<serde_json::Value> =
                        serde_json::from_str(list).map_err(|e| invalid(format!("in-list: {e}")))?;
                    if items.is_empty() {
                        "0".into()
                    } else {
                        for item in &items {
                            args.push(json_to_sql(field, item)?);
                        }
                        format!("{col} IN ({})", vec!["?"; items.len()].join(", "))
                    }
                }
            };
            clauses.push(clause);
        }
        if !clauses.is_empty() {
            sql.push_str(" WHERE ");
            sql.push_str(&clauses.join(" AND "));
        }
        if let Some(order) = &q.order_by {
            let field = field(decl, order)?;
            sql.push_str(&format!(
                " ORDER BY \"f_{}\" {}",
                field.name,
                if q.descending { "DESC" } else { "ASC" }
            ));
        }
        let limit = q.limit.unwrap_or(MAX_FIND_ROWS).min(MAX_FIND_ROWS);
        sql.push_str(&format!(" LIMIT {limit} OFFSET {}", q.offset));

        let db = self.lock().map_err(io)?;
        let mut stmt = db.prepare(&sql).map_err(io)?;
        let rows = stmt
            .query_map(params_from_iter(args), |r| {
                Ok((r.get::<_, String>(0)?, read_row(r, decl, 1)?))
            })
            .map_err(io)?;
        rows.collect::<Result<_, _>>().map_err(io)
    }

    pub fn put(
        &self,
        owner: &str,
        decl: &CollectionDecl,
        account: Option<i64>,
        key: &str,
        row: &Row,
    ) -> Result<(), HostError> {
        if decl.per_account && account.is_none() {
            return Err(invalid(format!(
                "{} is per-account; pass an account key",
                decl.name
            )));
        }
        for (name, _) in row {
            field(decl, name)?;
        }
        let mut values = Vec::with_capacity(decl.fields.len());
        for f in &decl.fields {
            let value = row.iter().find(|(n, _)| n == &f.name).map(|(_, v)| v);
            values.push(match value {
                None | Some(Value::Null) if f.optional => SqlValue::Null,
                None | Some(Value::Null) => return Err(invalid(format!("{} is required", f.name))),
                Some(v) => to_sql(f, v)?,
            });
        }
        let cols: Vec<String> = decl
            .fields
            .iter()
            .map(|f| format!("\"f_{}\"", f.name))
            .collect();
        let sql = format!(
            "INSERT OR REPLACE INTO \"{}\" (_key, _account, _updated, {}) VALUES (?, ?, ?, {})",
            table(owner, &decl.name),
            cols.join(", "),
            vec!["?"; cols.len()].join(", ")
        );
        let now = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map_or(0, |d| d.as_millis() as i64);
        let mut args = vec![
            SqlValue::Text(key.to_owned()),
            account.map_or(SqlValue::Null, SqlValue::Integer),
            SqlValue::Integer(now),
        ];
        args.extend(values);
        let db = self.lock().map_err(io)?;
        db.execute(&sql, params_from_iter(args)).map_err(io)?;
        Ok(())
    }

    pub fn remove(&self, owner: &str, decl: &CollectionDecl, key: &str) -> Result<(), HostError> {
        let db = self.lock().map_err(io)?;
        db.execute(
            &format!(
                "DELETE FROM \"{}\" WHERE _key = ?1",
                table(owner, &decl.name)
            ),
            [key],
        )
        .map_err(io)?;
        Ok(())
    }

    fn lock(&self) -> anyhow::Result<std::sync::MutexGuard<'_, Connection>> {
        self.db
            .lock()
            .map_err(|_| anyhow::anyhow!("collections lock poisoned"))
    }
}

fn ensure_one(
    tx: &rusqlite::Transaction<'_>,
    plugin: &str,
    decl: &CollectionDecl,
) -> anyhow::Result<()> {
    let tbl = table(plugin, &decl.name);
    let wanted: Vec<StoredField> = decl
        .fields
        .iter()
        .map(|f| StoredField {
            name: f.name.clone(),
            kind: format!("{:?}", f.kind),
        })
        .collect();
    let stored: Option<String> = tx
        .query_row(
            "SELECT fields FROM _collections WHERE tbl = ?1",
            [&tbl],
            |r| r.get(0),
        )
        .optional()?;
    let stored: Vec<StoredField> = match stored {
        Some(s) => serde_json::from_str(&s)?,
        None => Vec::new(),
    };
    let retyped = wanted
        .iter()
        .any(|w| stored.iter().any(|s| s.name == w.name && s.kind != w.kind));
    if retyped && !decl.reset {
        anyhow::bail!(
            "collection {} changes a field type without reset = true",
            decl.name
        );
    }
    if retyped {
        tx.execute_batch(&format!("DROP TABLE IF EXISTS \"{tbl}\""))?;
    }
    let base: Vec<&StoredField> = if retyped {
        Vec::new()
    } else {
        stored.iter().collect()
    };
    tx.execute_batch(&format!(
        "CREATE TABLE IF NOT EXISTS \"{tbl}\" (_key TEXT PRIMARY KEY, _account INTEGER, _updated INTEGER NOT NULL);
         CREATE INDEX IF NOT EXISTS \"{tbl}_account\" ON \"{tbl}\" (_account);"
    ))?;
    for f in &decl.fields {
        if !base.iter().any(|s| s.name == f.name) {
            tx.execute_batch(&format!(
                "ALTER TABLE \"{tbl}\" ADD COLUMN \"f_{}\" {}",
                f.name,
                sql_type(f.kind)
            ))?;
        }
        if f.indexed {
            tx.execute_batch(&format!(
                "CREATE INDEX IF NOT EXISTS \"{tbl}_{0}\" ON \"{tbl}\" (\"f_{0}\")",
                f.name
            ))?;
        }
    }
    // Dropped fields keep their column so a later version can bring them back
    let mut merged: Vec<StoredField> = wanted;
    for s in base {
        if !merged.iter().any(|m| m.name == s.name) {
            merged.push(StoredField {
                name: s.name.clone(),
                kind: s.kind.clone(),
            });
        }
    }
    tx.execute(
        "INSERT OR REPLACE INTO _collections (tbl, plugin, collection, version, fields) VALUES (?1, ?2, ?3, ?4, ?5)",
        params![tbl, plugin, decl.name, decl.version, serde_json::to_string(&merged)?],
    )?;
    Ok(())
}

/// Hashed so plugin ids and collection names never reach SQL as identifiers
fn table(plugin: &str, collection: &str) -> String {
    let digest = Sha256::digest(format!("{plugin}/{collection}"));
    format!("c_{}", &hex::encode(digest)[..16])
}

fn columns(decl: &CollectionDecl) -> String {
    decl.fields
        .iter()
        .map(|f| format!("\"f_{}\"", f.name))
        .collect::<Vec<_>>()
        .join(", ")
}

fn sql_type(kind: FieldType) -> &'static str {
    match kind {
        FieldType::String | FieldType::Json | FieldType::Ref => "TEXT",
        FieldType::Int | FieldType::Bool | FieldType::Timestamp => "INTEGER",
        FieldType::Double => "REAL",
        FieldType::Bytes => "BLOB",
    }
}

fn field<'a>(decl: &'a CollectionDecl, name: &str) -> Result<&'a FieldDecl, HostError> {
    decl.fields
        .iter()
        .find(|f| f.name == name)
        .ok_or_else(|| invalid(format!("{} has no field {name}", decl.name)))
}

fn to_sql(f: &FieldDecl, v: &Value) -> Result<SqlValue, HostError> {
    Ok(match (f.kind, v) {
        (FieldType::String | FieldType::Ref, Value::Str(s)) => SqlValue::Text(s.clone()),
        (FieldType::Json, Value::Json(s)) => {
            serde_json::from_str::<serde_json::Value>(s)
                .map_err(|e| invalid(format!("{}: {e}", f.name)))?;
            SqlValue::Text(s.clone())
        }
        (FieldType::Int, Value::Int(i)) | (FieldType::Timestamp, Value::Time(i)) => {
            SqlValue::Integer(*i)
        }
        (FieldType::Bool, Value::Boolean(b)) => SqlValue::Integer(i64::from(*b)),
        (FieldType::Double, Value::Float(d)) => SqlValue::Real(*d),
        (FieldType::Double, Value::Int(i)) => SqlValue::Real(*i as f64),
        (FieldType::Bytes, Value::Bytes(b)) => SqlValue::Blob(b.clone()),
        (_, Value::Null) if f.optional => SqlValue::Null,
        _ => return Err(invalid(format!("{} is {:?}", f.name, f.kind))),
    })
}

fn json_to_sql(f: &FieldDecl, v: &serde_json::Value) -> Result<SqlValue, HostError> {
    let misfit = || invalid(format!("in-list item {v} does not fit {}", f.name));
    let value = match (f.kind, v) {
        (FieldType::String | FieldType::Ref, serde_json::Value::String(s)) => Value::Str(s.clone()),
        (FieldType::Int, serde_json::Value::Number(n)) => {
            Value::Int(n.as_i64().ok_or_else(misfit)?)
        }
        (FieldType::Timestamp, serde_json::Value::Number(n)) => {
            Value::Time(n.as_i64().ok_or_else(misfit)?)
        }
        (FieldType::Double, serde_json::Value::Number(n)) => {
            Value::Float(n.as_f64().ok_or_else(misfit)?)
        }
        (FieldType::Bool, serde_json::Value::Bool(b)) => Value::Boolean(*b),
        _ => return Err(misfit()),
    };
    to_sql(f, &value)
}

fn read_row(r: &rusqlite::Row<'_>, decl: &CollectionDecl, offset: usize) -> rusqlite::Result<Row> {
    decl.fields
        .iter()
        .enumerate()
        .map(|(i, f)| {
            let raw = r.get_ref(offset + i)?;
            let value = match (f.kind, raw) {
                (_, ValueRef::Null) => Value::Null,
                (FieldType::String | FieldType::Ref, ValueRef::Text(t)) => {
                    Value::Str(String::from_utf8_lossy(t).into_owned())
                }
                (FieldType::Json, ValueRef::Text(t)) => {
                    Value::Json(String::from_utf8_lossy(t).into_owned())
                }
                (FieldType::Int, ValueRef::Integer(i)) => Value::Int(i),
                (FieldType::Timestamp, ValueRef::Integer(i)) => Value::Time(i),
                (FieldType::Bool, ValueRef::Integer(i)) => Value::Boolean(i != 0),
                (FieldType::Double, ValueRef::Real(d)) => Value::Float(d),
                (FieldType::Double, ValueRef::Integer(i)) => Value::Float(i as f64),
                (FieldType::Bytes, ValueRef::Blob(b)) => Value::Bytes(b.to_vec()),
                // A column a reset-less migration left with an old type
                _ => Value::Null,
            };
            Ok((f.name.clone(), value))
        })
        .collect()
}

fn invalid(msg: impl Into<String>) -> HostError {
    HostError::Invalid(msg.into())
}

fn io(e: impl std::fmt::Display) -> HostError {
    HostError::Io(e.to_string())
}
