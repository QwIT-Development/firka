//! Host side of the `firka:plugin` world.

wasmtime::component::bindgen!({
    path: "../../../firka_plugin_api/wit",
    world: "plugin",
});
