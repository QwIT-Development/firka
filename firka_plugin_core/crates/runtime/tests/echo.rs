//! End to end: build the echo plugin, sign it with the dev keys, install and run it.

use std::collections::HashMap;
use std::io::{Read, Write};
use std::net::TcpListener;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::{Arc, Mutex, OnceLock};
use std::time::{Duration, Instant};

use firka_plugin_runtime::bindings::exports::firka::plugin::hooks::AppState;
use firka_plugin_runtime::bindings::firka::plugin::accounts::Account;
use firka_plugin_runtime::bindings::firka::plugin::log::Level;
use firka_plugin_runtime::bindings::firka::plugin::notifications::Notification;
use firka_plugin_runtime::bindings::firka::plugin::types::{HostError, Value};
use firka_plugin_runtime::bindings::firka::plugin::ui_types::{EventData, NodeKind, UiEvent};
use firka_plugin_runtime::grants::{GrantSet, Permission};
use firka_plugin_runtime::host::{AppHost, Records, SchoolDataCall, UiCall};
use firka_plugin_runtime::install::install;
use firka_plugin_runtime::package::{pack_dir, sign};
use firka_plugin_runtime::runtime::{HookCall, Runtime, RuntimeConfig};
use firka_plugin_runtime::signature::{SigningKey, TrustAnchors};
use firka_plugin_runtime::worker::PluginError;

const ID: &str = "app.firka.echo";

#[derive(Default)]
struct TestHost {
    persisted: Mutex<Vec<(String, Value)>>,
}

impl AppHost for TestHost {
    fn log(&self, _: &str, _: Level, _: &str) {}

    fn persist_setting(&self, _: &str, key: &str, value: &Value) {
        if let Ok(mut p) = self.persisted.lock() {
            p.push((key.to_owned(), value.clone()));
        }
    }

    fn request_permission(&self, _: &str, _: &str) -> bool {
        false
    }

    fn post_notification(&self, _: &str, _: Notification) -> Result<(), HostError> {
        Ok(())
    }

    fn cancel_notification(&self, _: &str, _: &str) -> Result<(), HostError> {
        Ok(())
    }

    fn accounts(&self) -> Result<Vec<Account>, HostError> {
        Ok(Vec::new())
    }

    fn school_data(&self, _: &str, _: SchoolDataCall) -> Result<Option<Records>, HostError> {
        Ok(None)
    }

    fn ui(&self, _: &str, _: UiCall) -> Result<Option<String>, HostError> {
        Ok(None)
    }
}

fn crate_dir() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
}

/// The signed echo package, built once per test binary
fn echo_fpk() -> &'static [u8] {
    static FPK: OnceLock<Vec<u8>> = OnceLock::new();
    FPK.get_or_init(|| {
        let src = crate_dir().join("testdata/echo_plugin");
        let target = crate_dir().join("../../../target/guest");
        let status = Command::new(env!("CARGO"))
            .args(["build", "--release", "--target", "wasm32-wasip2"])
            .env("CARGO_TARGET_DIR", &target)
            .current_dir(&src)
            .status()
            .expect("cargo runs");
        assert!(status.success(), "echo plugin build failed");

        let stage = tempfile::tempdir().expect("tempdir");
        let dir = stage.path();
        std::fs::copy(src.join("firka-plugin.toml"), dir.join("firka-plugin.toml"))
            .expect("manifest");
        std::fs::create_dir(dir.join("l10n")).expect("l10n dir");
        std::fs::copy(src.join("l10n/en.json"), dir.join("l10n/en.json")).expect("l10n");
        std::fs::copy(
            target.join("wasm32-wasip2/release/echo_plugin.wasm"),
            dir.join("plugin.wasm"),
        )
        .expect("wasm");

        let dev = crate_dir().join("testdata/dev");
        let key = SigningKey::from_pem(
            &std::fs::read_to_string(dev.join("signer.key.pem")).expect("key"),
        )
        .expect("key parses");
        let chain = std::fs::read_to_string(dev.join("chain.pem")).expect("chain");
        sign(&pack_dir(dir).expect("pack"), &key, &chain).expect("sign")
    })
}

fn dev_anchors() -> TrustAnchors {
    let root = std::fs::read(crate_dir().join("testdata/dev/root.pem")).expect("dev root");
    let mut anchors = TrustAnchors::new();
    anchors
        .add_pem(std::str::from_utf8(&root).expect("utf8"))
        .expect("dev root parses");
    anchors
}

struct Setup {
    rt: Runtime,
    host: Arc<TestHost>,
    _dir: tempfile::TempDir,
}

fn setup(granted: &[&str], rewrite_base: Option<String>) -> Setup {
    let dir = tempfile::tempdir().expect("tempdir");
    let app_version = semver::Version::new(1, 4, 0);
    let installed = install(
        echo_fpk(),
        &dir.path().join("installed"),
        &dev_anchors(),
        &app_version,
    )
    .expect("install");
    let host = Arc::new(TestHost::default());
    let rt = Runtime::open(
        RuntimeConfig {
            data_dir: dir.path().join("data"),
            cache_dir: dir.path().join("cache"),
            app_version,
            locale: "en".into(),
            rewrite_base,
            headless: false,
            device_model: "test".into(),
            os_version: "1".into(),
            sdk_version: "1".into(),
        },
        Arc::clone(&host) as Arc<dyn AppHost>,
    )
    .expect("runtime");
    let grants = GrantSet::new(
        granted
            .iter()
            .map(|p| p.parse::<Permission>().expect("permission")),
    );
    rt.load(&installed.dir, grants, HashMap::new())
        .expect("load");
    Setup {
        rt,
        host,
        _dir: dir,
    }
}

const BASE: &[&str] = &["ui.screen", "hook.app-start", "hook.app-lifecycle"];

fn setting(rt: &Runtime, key: &str) -> Value {
    rt.settings(ID)
        .expect("settings")
        .remove(key)
        .expect("setting exists")
}

fn text_of(
    tree: &firka_plugin_runtime::bindings::firka::plugin::ui_types::UiTree,
    key: &str,
) -> String {
    let node = tree
        .nodes
        .iter()
        .find(|n| n.key.as_deref() == Some(key))
        .expect("keyed node");
    match &node.kind {
        NodeKind::Text(t) => t.value.clone(),
        _ => panic!("{key} is not text"),
    }
}

#[test]
fn renders_and_handles_events() {
    let s = setup(BASE, None);
    let tree = s.rt.render(ID, "screen:main".into()).expect("render");
    assert_eq!(text_of(&tree, "count"), "count=0");

    let event = UiEvent {
        surface: "screen:main".into(),
        handler: "inc".into(),
        data: EventData::Tap,
    };
    let tree =
        s.rt.handle_event(ID, event)
            .expect("event")
            .expect("re-render");
    assert_eq!(text_of(&tree, "count"), "count=1");
    assert!(matches!(setting(&s.rt, "count"), Value::Int(1)));
    let persisted = s.host.persisted.lock().expect("lock").clone();
    assert!(
        persisted
            .iter()
            .any(|(k, v)| k == "count" && matches!(v, Value::Int(1)))
    );
}

#[test]
fn undeclared_screens_and_missing_grants_are_refused() {
    let s = setup(BASE, None);
    assert!(matches!(
        s.rt.render(ID, "screen:nope".into()),
        Err(PluginError::Invalid(_))
    ));
    assert!(matches!(
        s.rt.home_cards(ID, 1),
        Err(PluginError::PermissionDenied(_))
    ));

    let s = setup(&["hook.app-start"], None);
    assert!(matches!(
        s.rt.render(ID, "screen:main".into()),
        Err(PluginError::PermissionDenied(_))
    ));
}

#[test]
fn http_without_grant_is_denied() {
    let s = setup(BASE, None);
    let results = s.rt.dispatch(HookCall::AppStart);
    assert!(results.iter().all(|(_, r)| r.is_ok()), "{results:?}");
    let Value::Str(last) = setting(&s.rt, "last_http") else {
        panic!("not a string")
    };
    assert!(
        last.contains("PermissionDenied") && last.contains("net.http"),
        "{last}"
    );
}

#[test]
fn http_with_grant_reaches_the_rewritten_host() {
    let listener = TcpListener::bind("127.0.0.1:0").expect("bind");
    let port = listener.local_addr().expect("addr").port();
    let server = std::thread::spawn(move || {
        let (mut conn, _) = listener.accept().expect("accept");
        let mut buf = [0u8; 1024];
        let n = conn.read(&mut buf).expect("read");
        conn.write_all(b"HTTP/1.1 204 No Content\r\nContent-Length: 0\r\n\r\n")
            .expect("write");
        String::from_utf8_lossy(&buf[..n]).into_owned()
    });
    let mut granted = BASE.to_vec();
    granted.push("net.http");
    let s = setup(&granted, Some(format!("http://127.0.0.1:{port}")));
    s.rt.dispatch(HookCall::AppStart);
    let Value::Str(last) = setting(&s.rt, "last_http") else {
        panic!("not a string")
    };
    assert_eq!(last, "ok:204");
    let request = server.join().expect("server");
    assert!(request.starts_with("GET / HTTP/1.1"), "{request}");
}

#[test]
fn storage_round_trips_and_settings_are_type_checked() {
    let s = setup(BASE, None);
    let results = s.rt.dispatch(HookCall::AppLifecycle(AppState::Resumed));
    assert!(results.iter().all(|(_, r)| r.is_ok()), "{results:?}");
    assert!(matches!(setting(&s.rt, "storage_ok"), Value::Str(v) if v == "1:hello"));
    let Value::Str(bad) = setting(&s.rt, "bad_set") else {
        panic!("not a string")
    };
    assert!(bad.starts_with("HostError::Invalid"), "{bad}");
    assert!(matches!(setting(&s.rt, "count"), Value::Int(0)));
}

#[test]
fn hooks_skip_plugins_without_the_permission() {
    let s = setup(&["ui.screen"], None);
    assert!(s.rt.dispatch(HookCall::AppStart).is_empty());
}

#[test]
fn a_runaway_render_times_out_and_the_plugin_recovers() {
    let s = setup(BASE, None);
    let start = Instant::now();
    assert!(matches!(
        s.rt.render(ID, "screen:loop".into()),
        Err(PluginError::Timeout)
    ));
    let took = start.elapsed();
    assert!(
        took >= Duration::from_secs(2) && took < Duration::from_secs(5),
        "{took:?}"
    );
    let tree =
        s.rt.render(ID, "screen:main".into())
            .expect("fresh instance renders");
    assert_eq!(text_of(&tree, "count"), "count=0");
}

#[test]
fn revoked_grants_apply_immediately() {
    let mut granted = BASE.to_vec();
    granted.push("ui.home-card");
    let s = setup(&granted, None);
    assert_eq!(s.rt.home_cards(ID, 1).expect("cards").len(), 1);
    let fewer = GrantSet::new(
        BASE.iter()
            .map(|p| p.parse::<Permission>().expect("permission")),
    );
    s.rt.set_grants(ID, fewer).expect("set grants");
    assert!(matches!(
        s.rt.home_cards(ID, 1),
        Err(PluginError::PermissionDenied(_))
    ));
}

#[test]
fn tampered_packages_do_not_install() {
    let mut bytes = echo_fpk().to_vec();
    // Flip a byte inside the zip's stored data rather than its headers
    let mid = bytes.len() / 2;
    bytes[mid] ^= 0xff;
    let dir = tempfile::tempdir().expect("tempdir");
    let result = install(
        &bytes,
        dir.path(),
        &dev_anchors(),
        &semver::Version::new(1, 4, 0),
    );
    assert!(result.is_err());
    assert!(!Path::new(&dir.path().join(ID)).join("0.1.0").exists());
}

#[test]
fn packages_signed_by_an_untrusted_root_do_not_install() {
    let dir = tempfile::tempdir().expect("tempdir");
    let result = install(
        echo_fpk(),
        dir.path(),
        &TrustAnchors::new(),
        &semver::Version::new(1, 4, 0),
    );
    assert!(result.is_err());
}
