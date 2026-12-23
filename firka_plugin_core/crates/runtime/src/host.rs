//! What plugins can call. Every gated function checks the plugin's current grants on each
//! call, so taking a permission back works without reloading the plugin.

use std::collections::HashMap;
use std::io::Read;
use std::sync::{Arc, RwLock};
use std::time::{Duration, Instant};

use wasmtime::StoreLimits;
use wasmtime::component::ResourceTable;
use wasmtime_wasi::{WasiCtx, WasiCtxView, WasiView};

use crate::bindings::firka::plugin::accounts::{self, Account};
use crate::bindings::firka::plugin::http::{self, Request, Response};
use crate::bindings::firka::plugin::log::{self, Level};
use crate::bindings::firka::plugin::notifications::{self, Notification};
use crate::bindings::firka::plugin::storage::{self, Query};
use crate::bindings::firka::plugin::types::{
    self, ClassAverageRecord, ClassGroupRecord, GradeRecord, HomeworkRecord, HostError,
    LessonRecord, MessageRecord, OmissionRecord, RecordKind, StudentRecord, SubjectRecord,
    TestRecord, TimeRange, Value,
};
use crate::bindings::firka::plugin::{i18n, permissions, school_data, settings, ui_host, ui_types};
use crate::collections::{Collections, Row};
use crate::grants::{GrantSet, Permission, RecordKind as Kind, UiPermission};
use crate::manifest::{Manifest, SettingDecl, SettingType, host_matches};

const MAX_RESPONSE_BYTES: u64 = 16 * 1024 * 1024;
const DEFAULT_HTTP_TIMEOUT: Duration = Duration::from_secs(30);
const MAX_HTTP_TIMEOUT: Duration = Duration::from_secs(120);

/// One kind of school records, for reads and upserts through the app
#[derive(Clone, Debug, serde::Serialize, serde::Deserialize)]
pub enum Records {
    Student(Vec<StudentRecord>),
    ClassGroups(Vec<ClassGroupRecord>),
    Grades(Vec<GradeRecord>),
    Lessons(Vec<LessonRecord>),
    Homework(Vec<HomeworkRecord>),
    Tests(Vec<TestRecord>),
    Omissions(Vec<OmissionRecord>),
    Messages(Vec<MessageRecord>),
    Subjects(Vec<SubjectRecord>),
    ClassAverages(Vec<ClassAverageRecord>),
}

impl Records {
    pub fn kind(&self) -> RecordKind {
        match self {
            Records::Student(_) => RecordKind::Student,
            Records::ClassGroups(_) => RecordKind::ClassGroups,
            Records::Grades(_) => RecordKind::Grades,
            Records::Lessons(_) => RecordKind::Lessons,
            Records::Homework(_) => RecordKind::Homework,
            Records::Tests(_) => RecordKind::Tests,
            Records::Omissions(_) => RecordKind::Omissions,
            Records::Messages(_) => RecordKind::Messages,
            Records::Subjects(_) => RecordKind::Subjects,
            Records::ClassAverages(_) => RecordKind::ClassAverages,
        }
    }
}

#[derive(Clone, Debug, serde::Serialize, serde::Deserialize)]
pub enum SchoolDataCall {
    Read {
        account: Option<i64>,
        kind: RecordKind,
        range: Option<TimeRange>,
    },
    Upsert {
        account: Option<i64>,
        records: Records,
    },
    Delete {
        account: Option<i64>,
        kind: RecordKind,
        uids: Vec<String>,
    },
}

#[derive(Clone, Debug, serde::Serialize, serde::Deserialize)]
pub enum UiCall {
    Invalidate(String),
    ShowSheet(String),
    ShowPopup {
        title: String,
        body: String,
        actions: Vec<(String, String)>,
    },
    Toast(String),
    Close(String),
}

/// The app side. Implemented over flutter_rust_bridge callbacks; every method may block
/// the calling plugin thread while Dart works.
pub trait AppHost: Send + Sync + 'static {
    fn log(&self, plugin: &str, level: Level, msg: &str);
    /// Saves a setting the plugin changed into the app's database
    fn persist_setting(&self, plugin: &str, key: &str, value: &Value);
    /// Shows the consent sheet; true if the user granted it, which the app also stores
    fn request_permission(&self, plugin: &str, permission: &str) -> bool;
    fn post_notification(&self, plugin: &str, n: Notification) -> Result<(), HostError>;
    fn cancel_notification(&self, plugin: &str, id: &str) -> Result<(), HostError>;
    fn accounts(&self) -> Result<Vec<Account>, HostError>;
    /// Reads return Some(records); writes return None
    fn school_data(&self, plugin: &str, call: SchoolDataCall)
    -> Result<Option<Records>, HostError>;
    /// ShowPopup returns the chosen action id; the rest return None
    fn ui(&self, plugin: &str, call: UiCall) -> Result<Option<String>, HostError>;
}

/// Per plugin, shared by every instance of it
pub struct PluginShared {
    pub manifest: Arc<Manifest>,
    pub grants: RwLock<GrantSet>,
    pub settings: RwLock<HashMap<String, Value>>,
    /// locale -> key -> text
    pub l10n: HashMap<String, HashMap<String, String>>,
}

impl PluginShared {
    pub fn id(&self) -> &str {
        &self.manifest.plugin.id
    }

    pub fn allows(&self, p: &Permission) -> bool {
        self.grants.read().is_ok_and(|g| g.allows(p))
    }

    /// The plugin's text for `key` in `locale`, falling back to its default locale
    pub fn text(&self, locale: &str, key: &str) -> Option<&str> {
        self.l10n
            .get(locale)
            .and_then(|m| m.get(key))
            .or_else(|| {
                self.l10n
                    .get(&self.manifest.plugin.default_locale)?
                    .get(key)
            })
            .map(String::as_str)
    }
}

/// Per runtime handle, shared by every plugin
pub struct RuntimeShared {
    pub host: Arc<dyn AppHost>,
    pub collections: Collections,
    pub locale: RwLock<String>,
    pub rewrite_base: RwLock<Option<String>>,
    pub headless: bool,
    /// Manifests of loaded plugins, for shared collection lookups
    pub manifests: RwLock<HashMap<String, Arc<Manifest>>>,
    pub http: ureq::Agent,
}

pub struct HostState {
    pub plugin: Arc<PluginShared>,
    pub rt: Arc<RuntimeShared>,
    pub wasi: WasiCtx,
    pub table: ResourceTable,
    pub limits: StoreLimits,
    /// When the running call runs out of budget; pushed back by time spent blocked in the host
    pub deadline: Instant,
}

impl WasiView for HostState {
    fn ctx(&mut self) -> WasiCtxView<'_> {
        WasiCtxView {
            ctx: &mut self.wasi,
            table: &mut self.table,
        }
    }
}

impl HostState {
    fn id(&self) -> &str {
        self.plugin.id()
    }

    fn require(&self, p: Permission) -> Result<(), HostError> {
        if self.plugin.allows(&p) {
            Ok(())
        } else {
            Err(HostError::PermissionDenied(p.to_string()))
        }
    }

    /// Time spent waiting on the network or on Dart does not count against the call budget
    fn blocking<R>(&mut self, f: impl FnOnce(&Self) -> R) -> R {
        let start = Instant::now();
        let out = f(self);
        self.deadline += start.elapsed();
        out
    }

    fn collection(
        &self,
        owner: Option<&str>,
        name: &str,
        write: bool,
    ) -> Result<(String, crate::manifest::CollectionDecl), HostError> {
        let own = self.id();
        let owner = owner.unwrap_or(own);
        let manifest = if owner == own {
            Arc::clone(&self.plugin.manifest)
        } else {
            let p = if write {
                Permission::ShareWrite {
                    owner: owner.into(),
                    collection: name.into(),
                }
            } else {
                Permission::ShareRead {
                    owner: owner.into(),
                    collection: name.into(),
                }
            };
            self.require(p)?;
            self.rt
                .manifests
                .read()
                .map_err(|_| HostError::Io("manifests lock poisoned".into()))?
                .get(owner)
                .cloned()
                .ok_or_else(|| HostError::NotFound(format!("plugin {owner} is not loaded")))?
        };
        let decl = manifest
            .collection(name)
            .cloned()
            .ok_or_else(|| HostError::NotFound(format!("{owner} has no collection {name}")))?;
        if owner != own
            && !(if write {
                decl.share.write
            } else {
                decl.share.read
            })
        {
            return Err(HostError::PermissionDenied(format!(
                "{owner}/{name} is not shared"
            )));
        }
        Ok((owner.to_owned(), decl))
    }
}

/// Checks `v` against the manifest declaration of the setting
pub fn check_setting(decl: &SettingDecl, v: &Value) -> Result<(), HostError> {
    let in_range = |x: f64| decl.min.is_none_or(|m| x >= m) && decl.max.is_none_or(|m| x <= m);
    let ok = match (decl.kind, v) {
        (SettingType::Bool, Value::Boolean(_)) => true,
        (SettingType::Int, Value::Int(i)) => in_range(*i as f64),
        (SettingType::Double, Value::Float(d)) => in_range(*d),
        (SettingType::String, Value::Str(_)) => true,
        (SettingType::Color, Value::Str(s)) => {
            s.len() == 9 && s.starts_with('#') && s[1..].chars().all(|c| c.is_ascii_hexdigit())
        }
        (SettingType::Enum, Value::Str(s)) => decl
            .options
            .as_ref()
            .is_some_and(|o| o.iter().any(|o| &o.value == s)),
        _ => false,
    };
    if ok {
        Ok(())
    } else {
        Err(HostError::Invalid(format!(
            "{} does not take {v:?}",
            decl.key
        )))
    }
}

/// The manifest default as a WIT value
pub fn default_value(decl: &SettingDecl) -> Value {
    match (&decl.default, decl.kind) {
        (toml::Value::Boolean(b), _) => Value::Boolean(*b),
        (toml::Value::Integer(i), SettingType::Double) => Value::Float(*i as f64),
        (toml::Value::Integer(i), _) => Value::Int(*i),
        (toml::Value::Float(f), _) => Value::Float(*f),
        (toml::Value::String(s), _) => Value::Str(s.clone()),
        _ => Value::Null,
    }
}

impl types::Host for HostState {}
impl ui_types::Host for HostState {}

impl log::Host for HostState {
    fn write(&mut self, level: Level, msg: String) {
        self.rt.host.log(self.id(), level, &msg);
    }
}

impl settings::Host for HostState {
    fn get(&mut self, key: String) -> Result<Value, HostError> {
        self.plugin
            .settings
            .read()
            .map_err(|_| HostError::Io("settings lock poisoned".into()))?
            .get(&key)
            .cloned()
            .ok_or_else(|| HostError::NotFound(format!("no setting {key}")))
    }

    fn set(&mut self, key: String, v: Value) -> Result<(), HostError> {
        let decl = self
            .plugin
            .manifest
            .setting(&key)
            .ok_or_else(|| HostError::NotFound(format!("no setting {key}")))?;
        check_setting(decl, &v)?;
        self.plugin
            .settings
            .write()
            .map_err(|_| HostError::Io("settings lock poisoned".into()))?
            .insert(key.clone(), v.clone());
        self.blocking(|s| s.rt.host.persist_setting(s.id(), &key, &v));
        Ok(())
    }
}

impl permissions::Host for HostState {
    fn granted(&mut self) -> Vec<String> {
        self.plugin
            .grants
            .read()
            .map(|g| g.iter().map(ToString::to_string).collect())
            .unwrap_or_default()
    }

    fn has(&mut self, permission: String) -> bool {
        permission.parse().is_ok_and(|p| self.plugin.allows(&p))
    }

    fn request(&mut self, permission: String) -> Result<bool, HostError> {
        let p: Permission = permission
            .parse()
            .map_err(|e: crate::grants::UnknownPermission| HostError::Invalid(e.to_string()))?;
        if self.plugin.allows(&p) {
            return Ok(true);
        }
        if self.rt.headless || !self.plugin.manifest.requests(&p) {
            return Ok(false);
        }
        let granted = self.blocking(|s| s.rt.host.request_permission(s.id(), &permission));
        if granted && let Ok(mut g) = self.plugin.grants.write() {
            *g = GrantSet::new(g.iter().cloned().chain([p]));
        }
        Ok(granted)
    }
}

impl i18n::Host for HostState {
    fn locale(&mut self) -> String {
        self.rt.locale.read().map(|l| l.clone()).unwrap_or_default()
    }

    fn text(&mut self, key: String, args: Vec<(String, String)>) -> String {
        let locale = self.locale();
        let Some(template) = self.plugin.text(&locale, &key) else {
            return key;
        };
        args.iter().fold(template.to_owned(), |t, (name, value)| {
            t.replace(&format!("{{{name}}}"), value)
        })
    }
}

impl storage::Host for HostState {
    fn get(
        &mut self,
        owner: Option<String>,
        collection: String,
        key: String,
    ) -> Result<Option<Row>, HostError> {
        let (owner, decl) = self.collection(owner.as_deref(), &collection, false)?;
        self.rt.collections.get(&owner, &decl, &key)
    }

    fn find(&mut self, q: Query) -> Result<Vec<(String, Row)>, HostError> {
        let (owner, decl) = self.collection(q.owner.as_deref(), &q.collection, false)?;
        self.rt.collections.find(&owner, &decl, &q)
    }

    fn put(
        &mut self,
        owner: Option<String>,
        collection: String,
        account_key: Option<i64>,
        key: String,
        r: Row,
    ) -> Result<(), HostError> {
        let (owner, decl) = self.collection(owner.as_deref(), &collection, true)?;
        self.rt
            .collections
            .put(&owner, &decl, account_key, &key, &r)
    }

    fn remove(
        &mut self,
        owner: Option<String>,
        collection: String,
        key: String,
    ) -> Result<(), HostError> {
        let (owner, decl) = self.collection(owner.as_deref(), &collection, true)?;
        self.rt.collections.remove(&owner, &decl, &key)
    }
}

impl http::Host for HostState {
    fn send(&mut self, req: Request) -> Result<Response, HostError> {
        self.require(Permission::NetHttp)?;
        let uri: ureq::http::Uri = req
            .url
            .parse()
            .map_err(|e| HostError::Invalid(format!("url: {e}")))?;
        let host = uri.host().unwrap_or_default();
        let hosts = self
            .plugin
            .manifest
            .net
            .as_ref()
            .map_or(&[][..], |n| &n.hosts[..]);
        if uri.scheme_str() != Some("https") || !hosts.iter().any(|h| host_matches(h, host)) {
            return Err(HostError::PermissionDenied(format!(
                "net.http to {}",
                req.url
            )));
        }
        let url = match &*self
            .rt
            .rewrite_base
            .read()
            .map_err(|_| HostError::Io("lock".into()))?
        {
            Some(base) => rewrite(&uri, base)?,
            None => req.url.clone(),
        };
        let timeout = req
            .timeout_ms
            .map_or(DEFAULT_HTTP_TIMEOUT, |ms| Duration::from_millis(ms.into()))
            .min(MAX_HTTP_TIMEOUT);
        self.blocking(|s| send(&s.rt.http, &req, &url, timeout))
    }
}

/// Mirrors the app's MockBackend.rewrite: scheme, host and port come from the mock server
fn rewrite(uri: &ureq::http::Uri, base: &str) -> Result<String, HostError> {
    let base: ureq::http::Uri = base
        .parse()
        .map_err(|e| HostError::Invalid(format!("mock url: {e}")))?;
    let authority = base
        .authority()
        .ok_or_else(|| HostError::Invalid("mock url has no host".into()))?;
    let path = uri.path_and_query().map_or("/", |p| p.as_str());
    Ok(format!(
        "{}://{authority}{path}",
        base.scheme_str().unwrap_or("http")
    ))
}

fn send(
    agent: &ureq::Agent,
    req: &Request,
    url: &str,
    timeout: Duration,
) -> Result<Response, HostError> {
    let method: ureq::http::Method = req
        .method
        .parse()
        .map_err(|_| HostError::Invalid(format!("method {}", req.method)))?;
    let mut builder = ureq::http::Request::builder().method(method).uri(url);
    for (name, value) in &req.headers {
        builder = builder.header(name, value);
    }
    let request = builder
        .body(req.body.clone().unwrap_or_default())
        .map_err(|e| HostError::Invalid(e.to_string()))?;
    let config = agent
        .configure_request(request)
        .timeout_global(Some(timeout))
        .build();
    let mut response = agent.run(config).map_err(|e| match e {
        ureq::Error::Timeout(_) => HostError::Timeout,
        e => HostError::Io(e.to_string()),
    })?;
    let status = response.status().as_u16();
    let headers = response
        .headers()
        .iter()
        .map(|(k, v)| {
            (
                k.to_string(),
                String::from_utf8_lossy(v.as_bytes()).into_owned(),
            )
        })
        .collect();
    let mut body = Vec::new();
    response
        .body_mut()
        .as_reader()
        .take(MAX_RESPONSE_BYTES)
        .read_to_end(&mut body)
        .map_err(|e| HostError::Io(e.to_string()))?;
    Ok(Response {
        status,
        headers,
        body,
    })
}

impl notifications::Host for HostState {
    fn post(&mut self, n: Notification) -> Result<(), HostError> {
        self.require(Permission::NotificationsPost)?;
        self.blocking(|s| s.rt.host.post_notification(s.id(), n))
    }

    fn cancel(&mut self, id: String) -> Result<(), HostError> {
        self.require(Permission::NotificationsPost)?;
        self.blocking(|s| s.rt.host.cancel_notification(s.id(), &id))
    }
}

impl accounts::Host for HostState {
    fn all(&mut self) -> Result<Vec<Account>, HostError> {
        self.require(Permission::AccountsRead)?;
        self.blocking(|s| s.rt.host.accounts())
    }
}

fn kind_of(k: RecordKind) -> Kind {
    match k {
        RecordKind::Student => Kind::Student,
        RecordKind::ClassGroups => Kind::ClassGroups,
        RecordKind::Grades => Kind::Grades,
        RecordKind::Lessons => Kind::Lessons,
        RecordKind::Homework => Kind::Homework,
        RecordKind::Tests => Kind::Tests,
        RecordKind::Omissions => Kind::Omissions,
        RecordKind::Messages => Kind::Messages,
        RecordKind::Subjects => Kind::Subjects,
        RecordKind::ClassAverages => Kind::ClassAverages,
    }
}

impl HostState {
    fn read(
        &mut self,
        account: Option<i64>,
        kind: RecordKind,
        range: Option<TimeRange>,
    ) -> Result<Records, HostError> {
        self.require(Permission::DataRead(kind_of(kind)))?;
        let call = SchoolDataCall::Read {
            account,
            kind,
            range,
        };
        let records = self.blocking(|s| s.rt.host.school_data(s.id(), call))?;
        records
            .filter(|r| r.kind() == kind)
            .ok_or_else(|| HostError::Io("the app returned the wrong record kind".into()))
    }

    fn write(&mut self, account: Option<i64>, records: Records) -> Result<(), HostError> {
        self.require(Permission::DataWrite(kind_of(records.kind())))?;
        let call = SchoolDataCall::Upsert { account, records };
        self.blocking(|s| s.rt.host.school_data(s.id(), call))
            .map(|_| ())
    }
}

/// One getter and one upsert per record kind, all alike
macro_rules! school_data {
    ($($get:ident $upsert:ident $variant:ident $record:ty, $($range:ident: $range_ty:ty)?;)*) => {
        impl school_data::Host for HostState {
            $(
                fn $get(&mut self, account_key: Option<i64> $(, $range: $range_ty)?) -> Result<Vec<$record>, HostError> {
                    #[allow(unused_mut, unused_assignments)]
                    let mut range: Option<TimeRange> = None;
                    $( range = $range.into(); )?
                    match self.read(account_key, RecordKind::$variant, range)? {
                        Records::$variant(rows) => Ok(rows),
                        _ => Err(HostError::Io("the app returned the wrong record kind".into())),
                    }
                }

                fn $upsert(&mut self, account_key: Option<i64>, rows: Vec<$record>) -> Result<(), HostError> {
                    self.write(account_key, Records::$variant(rows))
                }
            )*

            fn delete(&mut self, account_key: Option<i64>, kind: RecordKind, uids: Vec<String>) -> Result<(), HostError> {
                self.require(Permission::DataWrite(kind_of(kind)))?;
                let call = SchoolDataCall::Delete { account: account_key, kind, uids };
                self.blocking(|s| s.rt.host.school_data(s.id(), call)).map(|_| ())
            }
        }
    };
}

school_data! {
    student upsert_student Student StudentRecord,;
    class_groups upsert_class_groups ClassGroups ClassGroupRecord,;
    grades upsert_grades Grades GradeRecord,;
    lessons upsert_lessons Lessons LessonRecord, range: TimeRange;
    homework upsert_homework Homework HomeworkRecord, range: Option<TimeRange>;
    tests upsert_tests Tests TestRecord, range: Option<TimeRange>;
    omissions upsert_omissions Omissions OmissionRecord,;
    messages upsert_messages Messages MessageRecord, range: Option<TimeRange>;
    subjects upsert_subjects Subjects SubjectRecord,;
    class_averages upsert_class_averages ClassAverages ClassAverageRecord,;
}

impl ui_host::Host for HostState {
    fn invalidate(&mut self, surface: String) -> Result<(), HostError> {
        self.ui(UiCall::Invalidate(surface)).map(|_| ())
    }

    fn show_sheet(&mut self, id: String) -> Result<(), HostError> {
        self.require(Permission::Ui(UiPermission::Sheet))?;
        self.ui(UiCall::ShowSheet(id)).map(|_| ())
    }

    fn show_popup(
        &mut self,
        title: String,
        body: String,
        actions: Vec<(String, String)>,
    ) -> Result<Option<String>, HostError> {
        self.require(Permission::Ui(UiPermission::Sheet))?;
        self.ui(UiCall::ShowPopup {
            title,
            body,
            actions,
        })
    }

    fn toast(&mut self, text: String) -> Result<(), HostError> {
        self.require(Permission::Ui(UiPermission::Toast))?;
        self.ui(UiCall::Toast(text)).map(|_| ())
    }

    fn close(&mut self, surface: String) -> Result<(), HostError> {
        self.ui(UiCall::Close(surface)).map(|_| ())
    }
}

impl HostState {
    fn ui(&mut self, call: UiCall) -> Result<Option<String>, HostError> {
        if self.rt.headless {
            return Err(HostError::Invalid("no UI in a background run".into()));
        }
        self.blocking(|s| s.rt.host.ui(s.id(), call))
    }
}
