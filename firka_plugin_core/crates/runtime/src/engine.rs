//! The process-wide wasmtime engine and the compiled-component cache.

use std::hash::{DefaultHasher, Hash, Hasher};
use std::path::Path;
use std::sync::LazyLock;
use std::thread;
use std::time::Duration;

use sha2::{Digest, Sha512};
use wasmtime::component::Component;
use wasmtime::{Config, Engine};

/// How often the epoch advances; call budgets are counted in these ticks
pub const EPOCH_TICK: Duration = Duration::from_millis(10);

/// One engine per process: every isolate's runtime shares it and its epoch ticker
static ENGINE: LazyLock<Result<Engine, String>> =
    LazyLock::new(|| build().map_err(|e| format!("{e:#}")));

pub fn engine() -> anyhow::Result<&'static Engine> {
    ENGINE
        .as_ref()
        .map_err(|e| anyhow::anyhow!("wasmtime engine: {e}"))
}

fn build() -> anyhow::Result<Engine> {
    let mut config = Config::new();
    config.wasm_component_model(true).epoch_interruption(true);
    // Cranelift has no 32-bit ARM backend
    if cfg!(target_arch = "arm") {
        config.target("pulley32")?;
    }
    // iOS does not let an app run code it generated itself
    if cfg!(target_os = "ios") {
        config.target("pulley64")?;
        // iOS refuses the 4 GB wasmtime reserves per memory, so use its 32-bit defaults
        config.memory_reservation(10 << 20);
        config.memory_reservation_for_growth(1 << 20);
    }
    let engine = Engine::new(&config)?;
    let ticker = engine.clone();
    thread::Builder::new()
        .name("firka-plugin-epoch".into())
        .spawn(move || {
            loop {
                thread::sleep(EPOCH_TICK);
                ticker.increment_epoch();
            }
        })?;
    Ok(engine)
}

/// Compiles `wasm`, or loads the copy compiled earlier by the same engine build
pub fn load_component(engine: &Engine, wasm: &[u8], cache_dir: &Path) -> anyhow::Result<Component> {
    let mut hasher = DefaultHasher::new();
    engine.precompile_compatibility_hash().hash(&mut hasher);
    let name = format!(
        "{}-{:016x}.cwasm",
        hex::encode(Sha512::digest(wasm)),
        hasher.finish()
    );
    let path = cache_dir.join(name);
    if path.is_file() {
        // SAFETY: the cache directory is private to the app and every file in it was written
        // below by precompile_component; the name pins both the wasm hash and the engine build.
        match unsafe { Component::deserialize_file(engine, &path) } {
            Ok(component) => return Ok(component),
            Err(e) => tracing::warn!("recompiling {}: {e:#}", path.display()),
        }
    }
    let compiled = engine.precompile_component(wasm)?;
    std::fs::create_dir_all(cache_dir)?;
    let tmp = path.with_extension("tmp");
    std::fs::write(&tmp, &compiled)?;
    std::fs::rename(&tmp, &path)?;
    // SAFETY: the bytes were produced just above by this engine
    Ok(unsafe { Component::deserialize(engine, &compiled) }?)
}
