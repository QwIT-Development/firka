//! One plugin instance on its own thread. Calls queue up and run one at a time; a trap or
//! a timeout throws the instance away and the next call starts a fresh one.

use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, mpsc};
use std::thread;
use std::time::{Duration, Instant};

use wasmtime::{Store, UpdateDeadline};

use crate::bindings::exports::firka::plugin::lifecycle::InitContext;
use crate::bindings::{Plugin, PluginPre};
use crate::host::HostState;

pub const INIT_BUDGET: Duration = Duration::from_secs(10);

#[derive(Debug, thiserror::Error)]
pub enum PluginError {
    #[error("plugin {0} is not loaded")]
    NotLoaded(String),
    #[error("permission denied: {0}")]
    PermissionDenied(String),
    #[error("{0}")]
    Invalid(String),
    #[error("plugin init failed: {0}")]
    Init(String),
    #[error("plugin ran out of time")]
    Timeout,
    #[error("plugin crashed: {0}")]
    Trap(String),
    #[error("plugin thread is gone")]
    Gone,
}

#[derive(Debug, thiserror::Error)]
#[error("call budget used up")]
struct OutOfTime;

pub struct Live {
    pub store: Store<HostState>,
    pub plugin: Plugin,
    poisoned: bool,
}

impl Live {
    /// Runs one export call within `budget` of guest time
    pub fn call<R>(
        &mut self,
        budget: Duration,
        f: impl FnOnce(&mut Store<HostState>, &Plugin) -> wasmtime::Result<R>,
    ) -> Result<R, PluginError> {
        self.store.data_mut().deadline = Instant::now() + budget;
        self.store.set_epoch_deadline(1);
        let result = f(&mut self.store, &self.plugin);
        result.map_err(|e| {
            self.poisoned = true;
            if e.downcast_ref::<OutOfTime>().is_some() {
                PluginError::Timeout
            } else {
                PluginError::Trap(format!("{e:#}"))
            }
        })
    }
}

type Job = Box<dyn FnOnce(Result<&mut Live, PluginError>) + Send>;

pub type MakeState = Arc<dyn Fn() -> HostState + Send + Sync>;
pub type MakeInit = Arc<dyn Fn() -> InitContext + Send + Sync>;

pub struct Worker {
    tx: mpsc::Sender<Job>,
    busy: AtomicUsize,
}

impl Worker {
    pub fn spawn(
        name: &str,
        pre: PluginPre<HostState>,
        state: MakeState,
        init: MakeInit,
    ) -> Result<Arc<Self>, PluginError> {
        let (tx, rx) = mpsc::channel::<Job>();
        thread::Builder::new()
            .name(format!("plugin {name}"))
            .spawn(move || {
                let mut live: Option<Live> = None;
                for job in rx {
                    if live.as_ref().is_some_and(|l| l.poisoned) {
                        live = None;
                    }
                    if live.is_none() {
                        match instantiate(&pre, &state, &init) {
                            Ok(l) => live = Some(l),
                            Err(e) => {
                                job(Err(e));
                                continue;
                            }
                        }
                    }
                    match live.as_mut() {
                        Some(l) => job(Ok(l)),
                        None => job(Err(PluginError::Gone)),
                    }
                }
            })
            .map_err(|e| PluginError::Init(e.to_string()))?;
        Ok(Arc::new(Self {
            tx,
            busy: AtomicUsize::new(0),
        }))
    }

    pub fn busy(&self) -> usize {
        self.busy.load(Ordering::Relaxed)
    }

    /// Runs `f` on the plugin thread and waits for it
    pub fn run<R: Send + 'static>(
        &self,
        f: impl FnOnce(&mut Live) -> Result<R, PluginError> + Send + 'static,
    ) -> Result<R, PluginError> {
        let (reply, result) = mpsc::sync_channel(1);
        self.busy.fetch_add(1, Ordering::Relaxed);
        let sent = self.tx.send(Box::new(move |live| {
            // The caller may have given up waiting; nothing to do then
            let _ = reply.send(live.and_then(f));
        }));
        let out = match sent {
            Ok(()) => result.recv().unwrap_or(Err(PluginError::Gone)),
            Err(_) => Err(PluginError::Gone),
        };
        self.busy.fetch_sub(1, Ordering::Relaxed);
        out
    }
}

fn instantiate(
    pre: &PluginPre<HostState>,
    state: &MakeState,
    init: &MakeInit,
) -> Result<Live, PluginError> {
    let mut store = Store::new(pre.engine(), state());
    store.limiter(|s| &mut s.limits);
    store.epoch_deadline_callback(|ctx| {
        if Instant::now() >= ctx.data().deadline {
            Err(OutOfTime.into())
        } else {
            Ok(UpdateDeadline::Continue(1))
        }
    });
    store.data_mut().deadline = Instant::now() + INIT_BUDGET;
    store.set_epoch_deadline(1);
    let plugin = pre
        .instantiate(&mut store)
        .map_err(|e| PluginError::Init(format!("{e:#}")))?;
    let mut live = Live {
        store,
        plugin,
        poisoned: false,
    };
    live.call(INIT_BUDGET, |store, plugin| {
        plugin.firka_plugin_lifecycle().call_init(store, &init())
    })
    .and_then(|r| r.map_err(PluginError::Init))?;
    Ok(live)
}
