//! `storage` import.

pub use crate::bindings::firka::plugin::storage::Op;

use crate::bindings::firka::plugin::storage::{Condition, Query};
use crate::bindings::firka::plugin::types::{HostError, Value};

/// A row, as (field, value) pairs.
pub type Row = Vec<(String, Value)>;

/// Builds a `find` query. With neither [`Query::shared`] nor [`Query::account`] the rows
/// are the plugin's own, account-independent ones.
#[derive(Clone, Debug)]
pub struct QueryBuilder {
    inner: Query,
}

impl QueryBuilder {
    pub fn new(collection: &str) -> Self {
        Self {
            inner: Query {
                owner: None,
                collection: collection.to_owned(),
                account_key: None,
                conditions: Vec::new(),
                order_by: None,
                descending: false,
                limit: None,
                offset: 0,
            },
        }
    }

    /// Another plugin's collection; needs share.read:<id>/<collection>.
    pub fn shared(mut self, owner: &str) -> Self {
        self.inner.owner = Some(owner.to_owned());
        self
    }

    /// Only rows written for this account.
    pub fn account(mut self, account_key: i64) -> Self {
        self.inner.account_key = Some(account_key);
        self
    }

    pub fn r#where(mut self, field: &str, op: Op, value: Value) -> Self {
        self.inner.conditions.push(Condition {
            field: field.to_owned(),
            op,
            value,
        });
        self
    }

    pub fn order_by(mut self, field: &str) -> Self {
        self.inner.order_by = Some(field.to_owned());
        self
    }

    pub fn descending(mut self) -> Self {
        self.inner.descending = true;
        self
    }

    pub fn limit(mut self, limit: u32) -> Self {
        self.inner.limit = Some(limit);
        self
    }

    pub fn offset(mut self, offset: u32) -> Self {
        self.inner.offset = offset;
        self
    }
}

/// One of the plugin's `[[collections]]`.
pub struct Collection {
    name: String,
}

impl Collection {
    pub fn new(name: &str) -> Self {
        Self {
            name: name.to_owned(),
        }
    }

    /// Starts a query on this collection.
    pub fn query(&self) -> QueryBuilder {
        QueryBuilder::new(&self.name)
    }

    pub fn get(&self, key: &str) -> Result<Option<Row>, HostError> {
        crate::bindings::firka::plugin::storage::get(None, &self.name, key)
    }

    /// Returns (key, row) pairs.
    pub fn find(&self, q: QueryBuilder) -> Result<Vec<(String, Row)>, HostError> {
        crate::bindings::firka::plugin::storage::find(&q.inner)
    }

    /// Writes the row without an account.
    pub fn put(&self, key: &str, row: Row) -> Result<(), HostError> {
        self.put_for(None, key, row)
    }

    pub fn put_for(&self, account_key: Option<i64>, key: &str, row: Row) -> Result<(), HostError> {
        crate::bindings::firka::plugin::storage::put(None, &self.name, account_key, key, &row)
    }

    pub fn remove(&self, key: &str) -> Result<(), HostError> {
        crate::bindings::firka::plugin::storage::remove(None, &self.name, key)
    }
}

/// Reads `field` from a row.
pub fn field<'a>(row: &'a Row, field: &str) -> Option<&'a Value> {
    row.iter().find(|(k, _)| k == field).map(|(_, v)| v)
}
