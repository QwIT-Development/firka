//! `permissions` import.

pub use crate::bindings::firka::plugin::types::HostError;

/// Every permission granted right now.
pub fn granted() -> Vec<String> {
    crate::bindings::firka::plugin::permissions::granted()
}

/// Whether `permission` is granted right now.
pub fn has(permission: &str) -> bool {
    crate::bindings::firka::plugin::permissions::has(permission)
}

/// Asks the user for an optional permission from the manifest; true once granted.
pub fn request(permission: &str) -> Result<bool, HostError> {
    crate::bindings::firka::plugin::permissions::request(permission)
}
