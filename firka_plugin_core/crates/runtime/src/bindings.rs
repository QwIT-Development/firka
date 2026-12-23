//! Host side of the `firka:plugin` world. The serde derives give every WIT value one JSON
//! shape, which is how they cross into Dart.

wasmtime::component::bindgen!({
    path: "../../../firka_plugin_api/wit",
    world: "plugin",
    additional_derives: [serde::Serialize, serde::Deserialize],
});
