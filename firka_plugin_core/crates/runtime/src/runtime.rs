//! The runtime one app isolate talks to: loads installed plugins and calls into them only
//! where their grants allow.

use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex, RwLock};
use std::time::{Duration, Instant};

use wasmtime::StoreLimitsBuilder;
use wasmtime::component::{HasSelf, Linker, ResourceTable};
use wasmtime_wasi::WasiCtx;

use crate::bindings::exports::firka::plugin::backend::{BackendError, LegacyRecords};
use crate::bindings::exports::firka::plugin::hooks::AppState;
use crate::bindings::exports::firka::plugin::lifecycle::InitContext;
use crate::bindings::firka::plugin::accounts::Account;
use crate::bindings::firka::plugin::types::{
    ClassAverageRecord, ClassGroupRecord, GradeRecord, HomeworkRecord, LessonRecord, MessageRecord,
    OmissionRecord, RecordKind, Session, StudentRecord, SubjectRecord, TestRecord, TimeRange,
    Value,
};
use crate::bindings::firka::plugin::ui_types::{HomeCard, NodeKind, UiEvent, UiTree};
use crate::bindings::{Plugin, PluginPre};
use crate::collections::Collections;
use crate::engine;
use crate::grants::{GrantSet, Hook, Permission, UiPermission};
use crate::host::{AppHost, HostState, PluginShared, RuntimeShared, check_setting, default_value};
use crate::manifest::{Abi, Category, HOST_API, Manifest};
use crate::worker::{Live, MakeInit, MakeState, PluginError, Worker};

const UI_BUDGET: Duration = Duration::from_secs(2);
const HOOK_BUDGET: Duration = Duration::from_secs(30);
const BACKEND_BUDGET: Duration = Duration::from_secs(120);
const MAX_BACKEND_WORKERS: usize = 4;
const MAX_TREE_NODES: usize = 10_000;

pub struct RuntimeConfig {
    /// Holds `plugins.sqlite`
    pub data_dir: PathBuf,
    /// Compiled components; safe to wipe
    pub cache_dir: PathBuf,
    pub app_version: semver::Version,
    pub locale: String,
    pub rewrite_base: Option<String>,
    pub headless: bool,
    pub device_model: String,
    pub os_version: String,
    pub sdk_version: String,
}

struct Loaded {
    shared: Arc<PluginShared>,
    pre: PluginPre<HostState>,
    main: Arc<Worker>,
    /// Backend calls fan out so a slow fetch does not hold up the UI instance
    backend: Mutex<Vec<Arc<Worker>>>,
    make_state: MakeState,
    make_init: MakeInit,
}

pub struct Runtime {
    shared: Arc<RuntimeShared>,
    config: RuntimeConfig,
    plugins: RwLock<HashMap<String, Arc<Loaded>>>,
}

#[derive(Clone, Debug, serde::Serialize, serde::Deserialize)]
pub enum HookCall {
    AppStart,
    AppLifecycle(AppState),
    NotificationCheck(Vec<i64>),
    DataSynced {
        account: i64,
        kinds: Vec<RecordKind>,
    },
    AccountAdded(Account),
    AccountRemoved(i64),
}

impl HookCall {
    fn permission(&self) -> Permission {
        Permission::Hook(match self {
            HookCall::AppStart => Hook::AppStart,
            HookCall::AppLifecycle(_) => Hook::AppLifecycle,
            HookCall::NotificationCheck(_) => Hook::NotificationCheck,
            HookCall::DataSynced { .. } => Hook::DataSynced,
            HookCall::AccountAdded(_) | HookCall::AccountRemoved(_) => Hook::Account,
        })
    }
}

#[derive(Clone, Debug, serde::Serialize, serde::Deserialize)]
pub enum BackendCall {
    WebLoginStartUrl {
        platform: String,
        username: Option<String>,
        institution: Option<String>,
    },
    WebLoginIsRedirect(String),
    WebLoginComplete {
        platform: String,
        url: String,
    },
    PasswordLogin {
        platform: String,
        username: String,
        password: String,
    },
    RefreshSession(Session),
    FetchStudent(Session),
    FetchClassGroups(Session),
    FetchGrades(Session),
    FetchLessons(Session, TimeRange),
    FetchHomework(Session, Option<TimeRange>),
    FetchTests(Session, Option<TimeRange>),
    FetchOmissions(Session),
    FetchNoticeBoard(Session, Option<TimeRange>),
    FetchNotes(Session, Option<TimeRange>),
    FetchSubjects(Session),
    FetchClassAverages(Session, String),
    ImportLegacy(RecordKind, String),
}

impl BackendCall {
    /// The platform a login call targets
    fn platform(&self) -> Option<&str> {
        match self {
            BackendCall::WebLoginStartUrl { platform, .. }
            | BackendCall::WebLoginComplete { platform, .. }
            | BackendCall::PasswordLogin { platform, .. } => Some(platform),
            _ => None,
        }
    }
}

#[derive(Clone, Debug, serde::Serialize, serde::Deserialize)]
pub enum BackendReply {
    Url(String),
    IsRedirect(bool),
    Session(Session),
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
    Legacy(LegacyRecords),
}

#[derive(Debug, thiserror::Error)]
pub enum BackendCallError {
    #[error(transparent)]
    Plugin(#[from] PluginError),
    #[error("backend: {0:?}")]
    Backend(BackendError),
}

impl Runtime {
    pub fn open(config: RuntimeConfig, host: Arc<dyn AppHost>) -> anyhow::Result<Self> {
        engine::engine()?;
        std::fs::create_dir_all(&config.data_dir)?;
        let collections = Collections::open(&config.data_dir.join("plugins.sqlite"))?;
        let http = ureq::Agent::config_builder()
            .http_status_as_error(false)
            .max_redirects(0)
            .build()
            .new_agent();
        let shared = Arc::new(RuntimeShared {
            host,
            collections,
            locale: RwLock::new(config.locale.clone()),
            rewrite_base: RwLock::new(config.rewrite_base.clone()),
            headless: config.headless,
            manifests: RwLock::new(HashMap::new()),
            http,
        });
        Ok(Self {
            shared,
            config,
            plugins: RwLock::new(HashMap::new()),
        })
    }

    /// Loads an extracted, already verified plugin. `settings` is what the app stored; keys
    /// the manifest no longer has, or values that no longer fit, fall back to the default.
    pub fn load(
        &self,
        dir: &Path,
        grants: GrantSet,
        settings: HashMap<String, Value>,
    ) -> anyhow::Result<Arc<Manifest>> {
        let manifest = Arc::new(Manifest::parse(&std::fs::read_to_string(
            dir.join("firka-plugin.toml"),
        )?)?);
        let p = &manifest.plugin;
        anyhow::ensure!(
            p.api.runs_on(HOST_API),
            "{} needs plugin api {}, this app has {HOST_API}",
            p.id,
            p.api
        );
        anyhow::ensure!(
            p.min_app <= self.config.app_version,
            "{} needs Firka {}",
            p.id,
            p.min_app
        );
        anyhow::ensure!(
            p.abi == Abi::Component,
            "{}: dart-bridge plugins are not supported yet",
            p.id
        );

        let engine = engine::engine()?;
        let wasm = std::fs::read(dir.join(&p.entry))?;
        let component = engine::load_component(engine, &wasm, &self.config.cache_dir)?;
        let mut linker = Linker::<HostState>::new(engine);
        wasmtime_wasi::p2::add_to_linker_sync(&mut linker)?;
        Plugin::add_to_linker::<HostState, HasSelf<HostState>>(&mut linker, |s| s)?;
        let pre = PluginPre::new(linker.instantiate_pre(&component)?)?;

        if p.category == Category::Platform
            && let Ok(plugins) = self.plugins.read()
        {
            for other in plugins.values().filter(|o| o.shared.id() != p.id) {
                let theirs = &other.shared.manifest;
                let clash = (theirs.plugin.category == Category::Platform)
                    .then(|| {
                        manifest
                            .platforms
                            .iter()
                            .find(|pl| theirs.platforms.iter().any(|t| t.id == pl.id))
                    })
                    .flatten();
                if let Some(clash) = clash {
                    anyhow::bail!(
                        "{} and {} both provide platform {}",
                        p.id,
                        theirs.plugin.id,
                        clash.id
                    );
                }
            }
        }

        self.shared
            .collections
            .ensure(&p.id, &manifest.collections)?;

        let mut values: HashMap<String, Value> = manifest
            .settings
            .iter()
            .map(|d| (d.key.clone(), default_value(d)))
            .collect();
        for (key, value) in settings {
            if let Some(decl) = manifest.setting(&key)
                && check_setting(decl, &value).is_ok()
            {
                values.insert(key, value);
            }
        }

        let shared = Arc::new(PluginShared {
            manifest: Arc::clone(&manifest),
            grants: RwLock::new(grants),
            settings: RwLock::new(values),
            l10n: read_l10n(dir)?,
        });

        let make_state: MakeState = {
            let plugin = Arc::clone(&shared);
            let rt = Arc::clone(&self.shared);
            let memory = manifest.memory_mb() as usize * 1024 * 1024;
            Arc::new(move || HostState {
                plugin: Arc::clone(&plugin),
                rt: Arc::clone(&rt),
                wasi: WasiCtx::builder().build(),
                table: ResourceTable::new(),
                limits: StoreLimitsBuilder::new()
                    .memory_size(memory)
                    .instances(16)
                    .build(),
                deadline: Instant::now(),
            })
        };
        let make_init: MakeInit = {
            let plugin = Arc::clone(&shared);
            let rt = Arc::clone(&self.shared);
            let app_version = self.config.app_version.to_string();
            let (device_model, os_version, sdk_version) = (
                self.config.device_model.clone(),
                self.config.os_version.clone(),
                self.config.sdk_version.clone(),
            );
            Arc::new(move || InitContext {
                app_version: app_version.clone(),
                api: HOST_API.to_string(),
                locale: rt.locale.read().map(|l| l.clone()).unwrap_or_default(),
                granted: plugin
                    .grants
                    .read()
                    .map(|g| g.iter().map(ToString::to_string).collect())
                    .unwrap_or_default(),
                headless: rt.headless,
                device_model: device_model.clone(),
                os_version: os_version.clone(),
                sdk_version: sdk_version.clone(),
            })
        };

        let main = Worker::spawn(
            &p.id,
            pre.clone(),
            Arc::clone(&make_state),
            Arc::clone(&make_init),
        )?;
        // Start it now so a broken plugin fails to load instead of failing its first call
        main.run(|_| Ok(()))?;

        let loaded = Arc::new(Loaded {
            shared,
            pre,
            main,
            backend: Mutex::new(Vec::new()),
            make_state,
            make_init,
        });
        self.shared
            .manifests
            .write()
            .map_err(|_| anyhow::anyhow!("manifests lock poisoned"))?
            .insert(p.id.clone(), Arc::clone(&manifest));
        self.plugins
            .write()
            .map_err(|_| anyhow::anyhow!("plugins lock poisoned"))?
            .insert(p.id.clone(), loaded);
        Ok(manifest)
    }

    /// Stops the plugin; its threads end once queued calls finish
    pub fn unload(&self, id: &str) {
        if let Ok(mut plugins) = self.plugins.write() {
            plugins.remove(id);
        }
        if let Ok(mut manifests) = self.shared.manifests.write() {
            manifests.remove(id);
        }
    }

    /// Drops the collections of an uninstalled plugin
    pub fn forget(&self, id: &str) -> anyhow::Result<()> {
        self.unload(id);
        self.shared.collections.drop_plugin(id)
    }

    pub fn loaded(&self) -> Vec<Arc<Manifest>> {
        self.plugins
            .read()
            .map(|p| p.values().map(|l| Arc::clone(&l.shared.manifest)).collect())
            .unwrap_or_default()
    }

    /// Resolves a manifest label: `@key` from the plugin's translations, anything else as is
    pub fn label(&self, id: &str, label: &str) -> Result<String, PluginError> {
        let Some(key) = label.strip_prefix('@') else {
            return Ok(label.to_owned());
        };
        let loaded = self.get(id)?;
        let locale = self.shared.locale.read().map_err(|_| PluginError::Gone)?;
        Ok(loaded.shared.text(&locale, key).unwrap_or(key).to_owned())
    }

    /// The manifest of an extracted plugin and a resolver for its labels, without running it
    pub fn inspect(&self, dir: &Path) -> anyhow::Result<(Manifest, impl Fn(&str) -> String + use<>)> {
        let manifest = Manifest::parse(&std::fs::read_to_string(dir.join("firka-plugin.toml"))?)?;
        let l10n = read_l10n(dir)?;
        let locale = self.shared.locale.read().map(|l| l.clone()).unwrap_or_default();
        let fallback = manifest.plugin.default_locale.clone();
        let label = move |label: &str| {
            let Some(key) = label.strip_prefix('@') else {
                return label.to_owned();
            };
            [&locale, &fallback]
                .into_iter()
                .find_map(|l| l10n.get(l.as_str())?.get(key))
                .map_or_else(|| key.to_owned(), Clone::clone)
        };
        Ok((manifest, label))
    }

    pub fn manifest(&self, id: &str) -> Result<Arc<Manifest>, PluginError> {
        Ok(Arc::clone(&self.get(id)?.shared.manifest))
    }

    pub fn set_locale(&self, locale: String) {
        if let Ok(mut l) = self.shared.locale.write() {
            *l = locale;
        }
    }

    pub fn set_rewrite_base(&self, base: Option<String>) {
        if let Ok(mut b) = self.shared.rewrite_base.write() {
            *b = base;
        }
    }

    pub fn grants(&self, id: &str) -> Result<Vec<String>, PluginError> {
        let loaded = self.get(id)?;
        let grants = loaded.shared.grants.read().map_err(|_| PluginError::Gone)?;
        Ok(grants.iter().map(ToString::to_string).collect())
    }

    /// Replaces what the plugin may use and tells it
    pub fn set_grants(&self, id: &str, grants: GrantSet) -> Result<(), PluginError> {
        let loaded = self.get(id)?;
        let list: Vec<String> = grants.iter().map(ToString::to_string).collect();
        *loaded
            .shared
            .grants
            .write()
            .map_err(|_| PluginError::Gone)? = grants;
        loaded.main.run(move |live| {
            live.call(HOOK_BUDGET, |store, p| {
                p.firka_plugin_hooks()
                    .call_on_permissions_changed(store, &list)
            })
        })
    }

    pub fn settings(&self, id: &str) -> Result<HashMap<String, Value>, PluginError> {
        let loaded = self.get(id)?;
        let settings = loaded
            .shared
            .settings
            .read()
            .map_err(|_| PluginError::Gone)?;
        Ok(settings.clone())
    }

    /// A change the user made in the app; the app has stored it already
    pub fn set_setting(&self, id: &str, key: String, value: Value) -> Result<(), PluginError> {
        let loaded = self.get(id)?;
        let decl = loaded
            .shared
            .manifest
            .setting(&key)
            .ok_or_else(|| PluginError::Invalid(format!("no setting {key}")))?;
        check_setting(decl, &value).map_err(|e| PluginError::Invalid(format!("{e:?}")))?;
        loaded
            .shared
            .settings
            .write()
            .map_err(|_| PluginError::Gone)?
            .insert(key.clone(), value);
        loaded.main.run(move |live| {
            live.call(HOOK_BUDGET, |store, p| {
                p.firka_plugin_hooks().call_on_setting_changed(store, &key)
            })
        })
    }

    /// `surface` is `screen:<id>` for a declared screen or `sheet:<id>`
    pub fn render(&self, id: &str, surface: String) -> Result<UiTree, PluginError> {
        let loaded = self.get(id)?;
        check_surface(&loaded.shared, &surface)?;
        let shared = Arc::clone(&loaded.shared);
        loaded.main.run(move |live| {
            let tree = live.call(UI_BUDGET, |store, p| {
                p.firka_plugin_ui().call_render(store, &surface)
            })?;
            check_tree(&shared, &tree)?;
            Ok(tree)
        })
    }

    pub fn handle_event(&self, id: &str, event: UiEvent) -> Result<Option<UiTree>, PluginError> {
        let loaded = self.get(id)?;
        if !event.surface.starts_with("card:") {
            check_surface(&loaded.shared, &event.surface)?;
        } else if !loaded
            .shared
            .allows(&Permission::Ui(UiPermission::HomeCard))
        {
            return Err(PluginError::PermissionDenied("ui.home-card".into()));
        }
        let shared = Arc::clone(&loaded.shared);
        loaded.main.run(move |live| {
            let tree = live.call(UI_BUDGET, |store, p| {
                p.firka_plugin_ui().call_handle_event(store, &event)
            })?;
            if let Some(tree) = &tree {
                check_tree(&shared, tree)?;
            }
            Ok(tree)
        })
    }

    pub fn home_cards(&self, id: &str, account: i64) -> Result<Vec<HomeCard>, PluginError> {
        let loaded = self.get(id)?;
        if !loaded
            .shared
            .allows(&Permission::Ui(UiPermission::HomeCard))
        {
            return Err(PluginError::PermissionDenied("ui.home-card".into()));
        }
        let shared = Arc::clone(&loaded.shared);
        loaded.main.run(move |live| {
            let cards = live.call(UI_BUDGET, |store, p| {
                p.firka_plugin_ui().call_home_cards(store, account)
            })?;
            for card in &cards {
                check_tree(&shared, &card.tree)?;
            }
            Ok(cards)
        })
    }

    /// Calls the hook on every plugin granted it, all at once; one result per such plugin
    pub fn dispatch(&self, hook: HookCall) -> Vec<(String, Result<(), PluginError>)> {
        let permission = hook.permission();
        let targets: Vec<Arc<Loaded>> = self
            .plugins
            .read()
            .map(|p| {
                p.values()
                    .filter(|l| l.shared.allows(&permission))
                    .cloned()
                    .collect()
            })
            .unwrap_or_default();
        let handles: Vec<_> = targets
            .into_iter()
            .map(|loaded| {
                let hook = hook.clone();
                std::thread::spawn(move || {
                    let id = loaded.shared.id().to_owned();
                    (id, loaded.main.run(move |live| call_hook(live, &hook)))
                })
            })
            .collect();
        handles.into_iter().filter_map(|h| h.join().ok()).collect()
    }

    pub fn backend(&self, id: &str, call: BackendCall) -> Result<BackendReply, BackendCallError> {
        let loaded = self.get(id)?;
        if !loaded.shared.allows(&Permission::BackendProvide) {
            return Err(PluginError::PermissionDenied("backend.provide".into()).into());
        }
        let manifest = Arc::clone(&loaded.shared.manifest);
        if let Some(platform) = call.platform()
            && !manifest.provides(platform)
        {
            return Err(PluginError::Invalid(format!(
                "{} does not provide platform {platform}",
                manifest.plugin.id
            ))
            .into());
        }
        let worker = backend_worker(&loaded)?;
        let reply = worker
            .run(move |live| {
                live.call(BACKEND_BUDGET, |store, p| Ok(call_backend(store, p, call)))
            })?
            .map_err(BackendCallError::Backend)?;
        // Accounts are tied to the platform in their session, so a backend may not invent one
        if let BackendReply::Session(s) = &reply
            && !manifest.provides(&s.platform)
        {
            return Err(PluginError::Invalid(format!(
                "{} returned a session for platform {:?} it does not provide",
                manifest.plugin.id, s.platform
            ))
            .into());
        }
        Ok(reply)
    }

    fn get(&self, id: &str) -> Result<Arc<Loaded>, PluginError> {
        self.plugins
            .read()
            .map_err(|_| PluginError::Gone)?
            .get(id)
            .cloned()
            .ok_or_else(|| PluginError::NotLoaded(id.to_owned()))
    }
}

fn backend_worker(loaded: &Loaded) -> Result<Arc<Worker>, PluginError> {
    let mut pool = loaded.backend.lock().map_err(|_| PluginError::Gone)?;
    if let Some(idle) = pool.iter().find(|w| w.busy() == 0) {
        return Ok(Arc::clone(idle));
    }
    if pool.len() < MAX_BACKEND_WORKERS {
        let worker = Worker::spawn(
            loaded.shared.id(),
            loaded.pre.clone(),
            Arc::clone(&loaded.make_state),
            Arc::clone(&loaded.make_init),
        )?;
        pool.push(Arc::clone(&worker));
        return Ok(worker);
    }
    pool.iter()
        .min_by_key(|w| w.busy())
        .cloned()
        .ok_or(PluginError::Gone)
}

fn call_hook(live: &mut Live, hook: &HookCall) -> Result<(), PluginError> {
    live.call(HOOK_BUDGET, |store, p| {
        let hooks = p.firka_plugin_hooks();
        match hook {
            HookCall::AppStart => hooks.call_on_app_start(store).map(Ok),
            HookCall::AppLifecycle(state) => hooks.call_on_app_lifecycle(store, *state).map(Ok),
            HookCall::NotificationCheck(accounts) => {
                hooks.call_on_notification_check(store, accounts)
            }
            HookCall::DataSynced { account, kinds } => {
                hooks.call_on_data_synced(store, *account, kinds).map(Ok)
            }
            HookCall::AccountAdded(a) => hooks.call_on_account_added(store, a).map(Ok),
            HookCall::AccountRemoved(a) => hooks.call_on_account_removed(store, *a).map(Ok),
        }
    })?
    .map_err(PluginError::Invalid)
}

fn call_backend(
    store: &mut wasmtime::Store<HostState>,
    p: &Plugin,
    call: BackendCall,
) -> Result<BackendReply, BackendError> {
    let b = p.firka_plugin_backend();
    let trap = |e: wasmtime::Error| BackendError::Other(format!("{e:#}"));
    match call {
        BackendCall::WebLoginStartUrl {
            platform,
            username,
            institution,
        } => b
            .call_web_login_start_url(
                store,
                &platform,
                username.as_deref(),
                institution.as_deref(),
            )
            .map_err(trap)?
            .map(BackendReply::Url),
        BackendCall::WebLoginIsRedirect(url) => b
            .call_web_login_is_redirect(store, &url)
            .map_err(trap)
            .map(BackendReply::IsRedirect),
        BackendCall::WebLoginComplete { platform, url } => b
            .call_web_login_complete(store, &platform, &url)
            .map_err(trap)?
            .map(BackendReply::Session),
        BackendCall::PasswordLogin {
            platform,
            username,
            password,
        } => b
            .call_password_login(store, &platform, &username, &password)
            .map_err(trap)?
            .map(BackendReply::Session),
        BackendCall::RefreshSession(s) => b
            .call_refresh_session(store, &s)
            .map_err(trap)?
            .map(BackendReply::Session),
        BackendCall::FetchStudent(s) => b
            .call_fetch_student(store, &s)
            .map_err(trap)?
            .map(BackendReply::Student),
        BackendCall::FetchClassGroups(s) => b
            .call_fetch_class_groups(store, &s)
            .map_err(trap)?
            .map(BackendReply::ClassGroups),
        BackendCall::FetchGrades(s) => b
            .call_fetch_grades(store, &s)
            .map_err(trap)?
            .map(BackendReply::Grades),
        BackendCall::FetchLessons(s, r) => b
            .call_fetch_lessons(store, &s, r)
            .map_err(trap)?
            .map(BackendReply::Lessons),
        BackendCall::FetchHomework(s, r) => b
            .call_fetch_homework(store, &s, r)
            .map_err(trap)?
            .map(BackendReply::Homework),
        BackendCall::FetchTests(s, r) => b
            .call_fetch_tests(store, &s, r)
            .map_err(trap)?
            .map(BackendReply::Tests),
        BackendCall::FetchOmissions(s) => b
            .call_fetch_omissions(store, &s)
            .map_err(trap)?
            .map(BackendReply::Omissions),
        BackendCall::FetchNoticeBoard(s, r) => b
            .call_fetch_notice_board(store, &s, r)
            .map_err(trap)?
            .map(BackendReply::Messages),
        BackendCall::FetchNotes(s, r) => b
            .call_fetch_notes(store, &s, r)
            .map_err(trap)?
            .map(BackendReply::Messages),
        BackendCall::FetchSubjects(s) => b
            .call_fetch_subjects(store, &s)
            .map_err(trap)?
            .map(BackendReply::Subjects),
        BackendCall::FetchClassAverages(s, uid) => b
            .call_fetch_class_averages(store, &s, &uid)
            .map_err(trap)?
            .map(BackendReply::ClassAverages),
        BackendCall::ImportLegacy(kind, json) => b
            .call_import_legacy(store, kind, &json)
            .map_err(trap)?
            .map(BackendReply::Legacy),
    }
}

fn check_surface(plugin: &PluginShared, surface: &str) -> Result<(), PluginError> {
    if let Some(screen) = surface.strip_prefix("screen:") {
        if !plugin.allows(&Permission::Ui(UiPermission::Screen)) {
            return Err(PluginError::PermissionDenied("ui.screen".into()));
        }
        if !plugin.manifest.screens.iter().any(|s| s.id == screen) {
            return Err(PluginError::Invalid(format!(
                "{} declares no screen {screen}",
                plugin.id()
            )));
        }
        Ok(())
    } else if surface.starts_with("sheet:") {
        if plugin.allows(&Permission::Ui(UiPermission::Sheet)) {
            Ok(())
        } else {
            Err(PluginError::PermissionDenied("ui.sheet".into()))
        }
    } else {
        Err(PluginError::Invalid(format!("unknown surface {surface}")))
    }
}

/// The renderer walks trees without checks of its own, so reject bad indices, cycles and
/// canvas nodes without ui.canvas here
fn check_tree(plugin: &PluginShared, tree: &UiTree) -> Result<(), PluginError> {
    let bad = |msg: String| Err(PluginError::Invalid(format!("ui tree: {msg}")));
    let n = tree.nodes.len();
    if n == 0 || n > MAX_TREE_NODES {
        return bad(format!("{n} nodes"));
    }
    if tree.root as usize >= n {
        return bad("root out of range".into());
    }
    let canvas = plugin.allows(&Permission::Ui(UiPermission::Canvas));
    let mut parents = vec![0u32; n];
    for node in &tree.nodes {
        if matches!(node.kind, NodeKind::Canvas(_)) && !canvas {
            return Err(PluginError::PermissionDenied("ui.canvas".into()));
        }
        for child in children(&node.kind) {
            let Some(count) = parents.get_mut(child as usize) else {
                return bad(format!("child {child} out of range"));
            };
            *count += 1;
        }
    }
    // A tree: the root has no parent, everything else exactly one, all reachable from root
    if parents[tree.root as usize] != 0 {
        return bad("root has a parent".into());
    }
    if let Some(i) = parents
        .iter()
        .enumerate()
        .position(|(i, &c)| i != tree.root as usize && c > 1)
    {
        return bad(format!("node {i} has several parents"));
    }
    let mut seen = vec![false; n];
    let mut stack = vec![tree.root];
    while let Some(i) = stack.pop() {
        if std::mem::replace(&mut seen[i as usize], true) {
            return bad("cycle".into());
        }
        stack.extend(children(&tree.nodes[i as usize].kind));
    }
    Ok(())
}

fn children(kind: &NodeKind) -> Vec<u32> {
    match kind {
        NodeKind::Column(f) | NodeKind::Row(f) => f.children.clone(),
        NodeKind::Padding(p) => vec![p.child],
        NodeKind::Sized(s) => vec![s.child],
        NodeKind::Expanded(c) | NodeKind::Scroll(c) => vec![*c],
        NodeKind::Card(c) => c
            .left
            .iter()
            .chain(&c.center)
            .chain(&c.right)
            .copied()
            .collect(),
        NodeKind::ListView(l) => l.children.clone(),
        _ => Vec::new(),
    }
}

fn read_l10n(dir: &Path) -> anyhow::Result<HashMap<String, HashMap<String, String>>> {
    let mut out = HashMap::new();
    let Ok(entries) = std::fs::read_dir(dir.join("l10n")) else {
        return Ok(out);
    };
    for entry in entries {
        let path = entry?.path();
        if path.extension().is_some_and(|e| e == "json")
            && let Some(locale) = path.file_stem().and_then(|s| s.to_str())
        {
            let strings: HashMap<String, String> = serde_json::from_slice(&std::fs::read(&path)?)?;
            out.insert(locale.to_owned(), strings);
        }
    }
    Ok(out)
}
