//! Runs Firka plugins: signed `.fpk` packages holding a WebAssembly component that
//! implements the `firka:plugin` world.

pub mod bindings;
pub mod collections;
pub mod engine;
pub mod grants;
pub mod host;
pub mod index;
pub mod install;
pub mod manifest;
pub mod package;
pub mod runtime;
pub mod signature;
pub mod worker;
