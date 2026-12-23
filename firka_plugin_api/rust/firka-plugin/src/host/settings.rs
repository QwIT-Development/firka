//! `settings` import: the plugin's own `[[settings]]` keys.

use crate::bindings::firka::plugin::types::{HostError, Value};

/// Reads `key`; `invalid` when it holds another type.
pub fn get(key: &str) -> Result<Value, HostError> {
    crate::bindings::firka::plugin::settings::get(key)
}

fn get_as<T>(key: &str, f: impl FnOnce(Value) -> Option<T>) -> Result<T, HostError> {
    match f(get(key)?) {
        Some(v) => Ok(v),
        None => Err(HostError::Invalid(format!("{key} is not of that type"))),
    }
}

pub fn get_bool(key: &str) -> Result<bool, HostError> {
    get_as(key, |v| {
        if let Value::Boolean(b) = v {
            Some(b)
        } else {
            None
        }
    })
}

pub fn get_int(key: &str) -> Result<i64, HostError> {
    get_as(key, |v| if let Value::Int(i) = v { Some(i) } else { None })
}

pub fn get_double(key: &str) -> Result<f64, HostError> {
    get_as(key, |v| {
        if let Value::Float(f) = v {
            Some(f)
        } else {
            None
        }
    })
}

pub fn get_string(key: &str) -> Result<String, HostError> {
    get_as(key, |v| if let Value::Str(s) = v { Some(s) } else { None })
}

/// Writes `v`; `invalid` when it does not match the manifest type.
pub fn set(key: &str, v: Value) -> Result<(), HostError> {
    crate::bindings::firka::plugin::settings::set(key, &v)
}
