//! Guest SDK for Firka plugins. A plugin implements [`Plugin`] and declares
//! `firka_plugin::export!(MyPlugin)`; the host links the raw [`bindings`].

/// Raw wit-bindgen output for the `plugin` world.
pub mod bindings {
    wit_bindgen::generate!({
        path: "../../wit",
        world: "plugin",
        pub_export_macro: true,
        default_bindings_module: "firka_plugin::bindings",
    });
}

mod plugin;
#[doc(hidden)]
pub use plugin::__PluginExport;
pub use plugin::{AppState, Plugin};

mod host;
pub use host::{http, i18n, log, permissions, settings, storage, ui};
pub use ui::TreeBuilder;
