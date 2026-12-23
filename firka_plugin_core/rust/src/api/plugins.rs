//! What Dart sees of the plugin runtime. WIT values cross as JSON in serde's format, which
//! the Dart classes in `lib/src/wit` read and write; everything else is plain FRB types.

use std::collections::HashMap;
use std::path::PathBuf;
use std::sync::Arc;
use std::time::SystemTime;

use firka_plugin_runtime::bindings::firka::plugin::accounts::Account;
use firka_plugin_runtime::bindings::firka::plugin::log::Level;
use firka_plugin_runtime::bindings::firka::plugin::notifications::Notification;
use firka_plugin_runtime::bindings::firka::plugin::types::{HostError, Value};
use firka_plugin_runtime::grants::{GrantSet, Permission};
use firka_plugin_runtime::host::{AppHost, Records, SchoolDataCall, UiCall};
use firka_plugin_runtime::index::verify_index;
use firka_plugin_runtime::install::install;
use firka_plugin_runtime::manifest::{Manifest, SettingType};
use firka_plugin_runtime::runtime::{BackendCallError, BackendCall, HookCall, Runtime, RuntimeConfig};
use firka_plugin_runtime::signature::TrustAnchors;
use firka_plugin_runtime::worker::PluginError;
use flutter_rust_bridge::{DartFnFuture, frb};
use futures::executor::block_on;
use serde::Serialize;
use serde::de::DeserializeOwned;

pub struct RuntimeOptions {
    pub data_dir: String,
    pub cache_dir: String,
    /// Extracted packages go to `<installed_dir>/<id>/<version>`
    pub installed_dir: String,
    pub app_version: String,
    pub locale: String,
    pub rewrite_base: Option<String>,
    pub headless: bool,
    pub device_model: String,
    pub os_version: String,
    pub sdk_version: String,
    /// Also trust the Firka Dev Root; ignored unless built with the dev-root feature
    pub allow_dev_root: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PluginErrorKind {
    NotLoaded,
    PermissionDenied,
    Invalid,
    Init,
    Timeout,
    Trap,
    Gone,
    /// `message` is the JSON of the WIT backend-error
    Backend,
    Other,
}

/// Raised to Dart as an exception
#[derive(Debug)]
#[frb(dart_code = "
  @override
  String toString() => 'PluginCallError(${kind.name}): $message';
")]
pub struct PluginCallError {
    pub kind: PluginErrorKind,
    pub message: String,
}

impl PluginCallError {
    fn new(kind: PluginErrorKind, message: impl Into<String>) -> Self {
        Self { kind, message: message.into() }
    }
}

impl From<PluginError> for PluginCallError {
    fn from(e: PluginError) -> Self {
        let kind = match e {
            PluginError::NotLoaded(_) => PluginErrorKind::NotLoaded,
            PluginError::PermissionDenied(_) => PluginErrorKind::PermissionDenied,
            PluginError::Invalid(_) => PluginErrorKind::Invalid,
            PluginError::Init(_) => PluginErrorKind::Init,
            PluginError::Timeout => PluginErrorKind::Timeout,
            PluginError::Trap(_) => PluginErrorKind::Trap,
            PluginError::Gone => PluginErrorKind::Gone,
        };
        Self::new(kind, e.to_string())
    }
}

impl From<anyhow::Error> for PluginCallError {
    fn from(e: anyhow::Error) -> Self {
        Self::new(PluginErrorKind::Other, format!("{e:#}"))
    }
}

impl From<serde_json::Error> for PluginCallError {
    fn from(e: serde_json::Error) -> Self {
        Self::new(PluginErrorKind::Invalid, format!("json: {e}"))
    }
}

pub struct EnumOptionInfo {
    pub value: String,
    pub label: String,
}

pub struct SettingInfo {
    pub key: String,
    /// bool | int | double | enum | string | color
    pub kind: String,
    /// JSON of the WIT value
    pub default_json: String,
    pub label: String,
    pub subtitle: Option<String>,
    pub group: Option<String>,
    pub min: Option<f64>,
    pub max: Option<f64>,
    pub step: Option<f64>,
    pub options: Vec<EnumOptionInfo>,
}

pub struct SubPlatformInfo {
    /// The leaf id accounts are on, `<platform>/<sub>`
    pub id: String,
    pub name: String,
}

/// In platform plugins a platform the user can log in to; elsewhere a platform id the
/// plugin works with, without name or subs
pub struct PlatformInfo {
    pub id: String,
    pub name: Option<String>,
    pub icon: Option<String>,
    pub subs: Vec<SubPlatformInfo>,
}

pub struct ScreenInfo {
    pub id: String,
    pub title: String,
    pub icon: String,
}

pub struct BackendInfo {
    pub id: String,
    pub display_name: String,
    pub lesson_chunk_days: u32,
    pub web_login: bool,
    pub password_login: bool,
    pub legacy_cache_salt: bool,
}

/// A manifest, with `@key` labels already translated
pub struct PluginInfo {
    pub id: String,
    pub name: String,
    pub description: Option<String>,
    pub version: String,
    pub api: String,
    pub category: String,
    pub dir: String,
    pub required: Vec<String>,
    pub optional: Vec<String>,
    /// The subset of optional permissions the consent sheet shows as switches
    pub sensitive: Vec<String>,
    pub settings: Vec<SettingInfo>,
    pub screens: Vec<ScreenInfo>,
    pub backend: Option<BackendInfo>,
    /// Empty in a non-platform plugin means it works with every platform
    pub platforms: Vec<PlatformInfo>,
}

pub struct HookResult {
    pub plugin: String,
    pub error: Option<String>,
}

#[frb(opaque)]
pub struct PluginRuntime {
    rt: Runtime,
    anchors: TrustAnchors,
    installed_dir: PathBuf,
    app_version: semver::Version,
}

type HostCall = Box<dyn Fn(String, String, String) -> DartFnFuture<String> + Send + Sync>;
type LogCall = Box<dyn Fn(String, String, String) -> DartFnFuture<()> + Send + Sync>;

/// Every app-side call goes through one Dart dispatcher: (plugin, method, JSON args) to
/// JSON `{"Ok": value}` or `{"Err": host-error}`
struct DartHost {
    call: HostCall,
    log: LogCall,
}

impl DartHost {
    fn call<A: Serialize, R: DeserializeOwned>(&self, plugin: &str, method: &str, args: &A) -> Result<R, HostError> {
        let args = serde_json::to_string(args).map_err(|e| HostError::Invalid(e.to_string()))?;
        let reply = block_on((self.call)(plugin.to_owned(), method.to_owned(), args));
        serde_json::from_str::<Result<R, HostError>>(&reply)
            .map_err(|e| HostError::Io(format!("bad reply to {method}: {e}")))?
    }
}

impl AppHost for DartHost {
    fn log(&self, plugin: &str, level: Level, msg: &str) {
        let level = match level {
            Level::Debug => "debug",
            Level::Info => "info",
            Level::Warn => "warn",
            Level::Error => "error",
        };
        block_on((self.log)(plugin.to_owned(), level.to_owned(), msg.to_owned()));
    }

    fn persist_setting(&self, plugin: &str, key: &str, value: &Value) {
        if let Err(e) = self.call::<_, ()>(plugin, "persist_setting", &(key, value)) {
            tracing::warn!("{plugin}: setting {key} not saved: {e:?}");
        }
    }

    fn request_permission(&self, plugin: &str, permission: &str) -> bool {
        self.call(plugin, "request_permission", &permission).unwrap_or(false)
    }

    fn post_notification(&self, plugin: &str, n: Notification) -> Result<(), HostError> {
        self.call(plugin, "post_notification", &n)
    }

    fn cancel_notification(&self, plugin: &str, id: &str) -> Result<(), HostError> {
        self.call(plugin, "cancel_notification", &id)
    }

    fn accounts(&self) -> Result<Vec<Account>, HostError> {
        self.call("", "accounts", &())
    }

    fn school_data(&self, plugin: &str, call: SchoolDataCall) -> Result<Option<Records>, HostError> {
        self.call(plugin, "school_data", &call)
    }

    fn ui(&self, plugin: &str, call: UiCall) -> Result<Option<String>, HostError> {
        self.call(plugin, "ui", &call)
    }
}

impl PluginRuntime {
    pub fn open(
        options: RuntimeOptions,
        host_call: impl Fn(String, String, String) -> DartFnFuture<String> + Send + Sync + 'static,
        log: impl Fn(String, String, String) -> DartFnFuture<()> + Send + Sync + 'static,
    ) -> Result<PluginRuntime, PluginCallError> {
        let app_version = semver::Version::parse(&options.app_version).map_err(|e| PluginCallError::new(PluginErrorKind::Invalid, e.to_string()))?;
        let anchors = TrustAnchors::firka(options.allow_dev_root);
        let host = Arc::new(DartHost { call: Box::new(host_call), log: Box::new(log) });
        let rt = Runtime::open(
            RuntimeConfig {
                data_dir: options.data_dir.into(),
                cache_dir: options.cache_dir.into(),
                app_version: app_version.clone(),
                locale: options.locale,
                rewrite_base: options.rewrite_base,
                headless: options.headless,
                device_model: options.device_model,
                os_version: options.os_version,
                sdk_version: options.sdk_version,
            },
            host,
        )?;
        Ok(PluginRuntime { rt, anchors, installed_dir: options.installed_dir.into(), app_version })
    }

    /// Verifies and extracts a package; load it once the user has agreed to its permissions
    pub fn install(&self, bytes: Vec<u8>) -> Result<PluginInfo, PluginCallError> {
        let installed = install(&bytes, &self.installed_dir, &self.anchors, &self.app_version)?;
        self.inspect(installed.dir.to_string_lossy().into_owned())
    }

    /// The manifest of an extracted plugin, without running it
    pub fn inspect(&self, dir: String) -> Result<PluginInfo, PluginCallError> {
        let (manifest, label) = self.rt.inspect(dir.as_ref())?;
        Ok(info(&manifest, &dir, label))
    }

    /// Deletes an extracted version that was declined or replaced
    pub fn remove_installed(&self, id: String, version: String) -> Result<(), PluginCallError> {
        let dir = self.installed_dir.join(&id).join(&version);
        if !dir.starts_with(&self.installed_dir) || id.contains("..") || version.contains("..") {
            return Err(PluginCallError::new(PluginErrorKind::Invalid, "bad plugin path"));
        }
        if dir.exists() {
            std::fs::remove_dir_all(dir).map_err(|e| PluginCallError::new(PluginErrorKind::Other, e.to_string()))?;
        }
        Ok(())
    }

    /// `settings_json` maps keys to WIT value JSON, as the app stored them
    pub fn load(&self, dir: String, grants: Vec<String>, settings_json: String) -> Result<PluginInfo, PluginCallError> {
        let settings: HashMap<String, Value> = serde_json::from_str(&settings_json)?;
        let manifest = self.rt.load(dir.as_ref(), grant_set(&grants)?, settings)?;
        let id = manifest.plugin.id.clone();
        Ok(info(&manifest, &dir, |l| self.rt.label(&id, l).unwrap_or_else(|_| l.to_owned())))
    }

    pub fn unload(&self, id: String) {
        self.rt.unload(&id);
    }

    /// Unloads the plugin and drops its stored collections
    pub fn forget(&self, id: String) -> Result<(), PluginCallError> {
        Ok(self.rt.forget(&id)?)
    }

    pub fn set_grants(&self, id: String, grants: Vec<String>) -> Result<(), PluginCallError> {
        Ok(self.rt.set_grants(&id, grant_set(&grants)?)?)
    }

    /// JSON of `{key: value}`
    pub fn settings_json(&self, id: String) -> Result<String, PluginCallError> {
        Ok(serde_json::to_string(&self.rt.settings(&id)?)?)
    }

    pub fn set_setting(&self, id: String, key: String, value_json: String) -> Result<(), PluginCallError> {
        Ok(self.rt.set_setting(&id, key, serde_json::from_str(&value_json)?)?)
    }

    /// JSON of the ui-tree
    pub fn render(&self, id: String, surface: String) -> Result<String, PluginCallError> {
        Ok(serde_json::to_string(&self.rt.render(&id, surface)?)?)
    }

    pub fn handle_event(&self, id: String, event_json: String) -> Result<Option<String>, PluginCallError> {
        let tree = self.rt.handle_event(&id, serde_json::from_str(&event_json)?)?;
        Ok(tree.map(|t| serde_json::to_string(&t)).transpose()?)
    }

    /// JSON list of home-card
    pub fn home_cards(&self, id: String, account: i64) -> Result<String, PluginCallError> {
        Ok(serde_json::to_string(&self.rt.home_cards(&id, account)?)?)
    }

    pub fn dispatch(&self, hook_json: String) -> Result<Vec<HookResult>, PluginCallError> {
        let hook: HookCall = serde_json::from_str(&hook_json)?;
        Ok(self
            .rt
            .dispatch(hook)
            .into_iter()
            .map(|(plugin, r)| HookResult { plugin, error: r.err().map(|e| e.to_string()) })
            .collect())
    }

    /// JSON of the BackendCall in, JSON of the BackendReply out
    pub fn backend(&self, id: String, call_json: String) -> Result<String, PluginCallError> {
        let call: BackendCall = serde_json::from_str(&call_json)?;
        match self.rt.backend(&id, call) {
            Ok(reply) => Ok(serde_json::to_string(&reply)?),
            Err(BackendCallError::Backend(e)) => Err(PluginCallError::new(PluginErrorKind::Backend, serde_json::to_string(&e)?)),
            Err(BackendCallError::Plugin(e)) => Err(e.into()),
        }
    }

    /// The update index as JSON, if it is signed and not older than `min_sequence`
    pub fn verify_index(
        &self,
        json: Vec<u8>,
        signature: Vec<u8>,
        chain_pem: String,
        min_sequence: u64,
    ) -> Result<String, PluginCallError> {
        let index = verify_index(&json, &signature, &chain_pem, &self.anchors, SystemTime::now(), min_sequence)
            .map_err(|e| PluginCallError::new(PluginErrorKind::Invalid, e.to_string()))?;
        Ok(serde_json::to_string(&index)?)
    }

    #[frb(sync)]
    pub fn label(&self, id: String, label: String) -> String {
        self.rt.label(&id, &label).unwrap_or(label)
    }

    #[frb(sync)]
    pub fn set_locale(&self, locale: String) {
        self.rt.set_locale(locale);
    }

    #[frb(sync)]
    pub fn set_rewrite_base(&self, base: Option<String>) {
        self.rt.set_rewrite_base(base);
    }
}

fn grant_set(grants: &[String]) -> Result<GrantSet, PluginCallError> {
    let parsed = grants
        .iter()
        .map(|g| g.parse::<Permission>())
        .collect::<Result<Vec<_>, _>>()
        .map_err(|e| PluginCallError::new(PluginErrorKind::Invalid, e.to_string()))?;
    Ok(GrantSet::new(parsed))
}

fn info(m: &Manifest, dir: &str, label: impl Fn(&str) -> String) -> PluginInfo {
    let p = &m.plugin;
    PluginInfo {
        id: p.id.clone(),
        name: label(&p.name),
        description: p.description.as_deref().map(&label),
        version: p.version.to_string(),
        api: p.api.to_string(),
        category: serde_json::to_value(p.category)
            .ok()
            .and_then(|v| v.as_str().map(str::to_owned))
            .unwrap_or_default(),
        dir: dir.to_owned(),
        required: m.permissions.required.clone(),
        optional: m.permissions.optional.clone(),
        sensitive: m.optional().filter(Permission::is_sensitive).map(|p| p.to_string()).collect(),
        settings: m
            .settings
            .iter()
            .map(|s| SettingInfo {
                key: s.key.clone(),
                kind: match s.kind {
                    SettingType::Bool => "bool",
                    SettingType::Int => "int",
                    SettingType::Double => "double",
                    SettingType::Enum => "enum",
                    SettingType::String => "string",
                    SettingType::Color => "color",
                }
                .to_owned(),
                default_json: serde_json::to_string(&firka_plugin_runtime::host::default_value(s)).unwrap_or_default(),
                label: label(&s.label),
                subtitle: s.subtitle.as_deref().map(&label),
                group: s.group.as_deref().map(&label),
                min: s.min,
                max: s.max,
                step: s.step,
                options: s
                    .options
                    .iter()
                    .flatten()
                    .map(|o| EnumOptionInfo { value: o.value.clone(), label: label(&o.label) })
                    .collect(),
            })
            .collect(),
        screens: m
            .screens
            .iter()
            .map(|s| ScreenInfo { id: s.id.clone(), title: label(&s.title), icon: s.icon.clone() })
            .collect(),
        platforms: m
            .platforms
            .iter()
            .map(|p| PlatformInfo {
                id: p.id.clone(),
                name: p.name.as_deref().map(&label),
                icon: p.icon.clone(),
                subs: p
                    .subs
                    .iter()
                    .map(|s| SubPlatformInfo { id: format!("{}/{}", p.id, s.id), name: label(&s.name) })
                    .collect(),
            })
            .collect(),
        backend: m.backend.as_ref().map(|b| BackendInfo {
            id: b.id.clone(),
            display_name: label(&b.display_name),
            lesson_chunk_days: b.lesson_chunk_days,
            web_login: b.login.contains(&firka_plugin_runtime::manifest::LoginKind::Web),
            password_login: b.login.contains(&firka_plugin_runtime::manifest::LoginKind::Password),
            legacy_cache_salt: b.legacy_cache_salt,
        }),
    }
}

#[frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
    // the default lets wasmtime's per-call trace through, a few lines for
    // every plugin call
    log::set_max_level(log::LevelFilter::Info);
}
