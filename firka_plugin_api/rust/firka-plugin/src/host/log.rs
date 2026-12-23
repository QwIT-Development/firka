//! `log` import: messages go to the app's log.

pub use crate::bindings::firka::plugin::log::Level;

/// Logs at `level`.
pub fn write(level: Level, msg: &str) {
    crate::bindings::firka::plugin::log::write(level, msg);
}

pub fn debug(msg: &str) {
    write(Level::Debug, msg);
}

pub fn info(msg: &str) {
    write(Level::Info, msg);
}

pub fn warn(msg: &str) {
    write(Level::Warn, msg);
}

pub fn error(msg: &str) {
    write(Level::Error, msg);
}
