# firka_plugin_api

The contract between Firka and its plugins. A plugin is a signed `.fpk` package holding a
WebAssembly component, a `firka-plugin.toml` manifest, translations and assets. The host
runs it in wasmtime (`firka_plugin_core`) and links only the host interfaces its granted
permissions allow.

- `wit/`: the WIT package `firka:plugin@1.0.0`, the source of truth for every call
- `spec/manifest.md`: `firka-plugin.toml`
- `spec/permissions.md`: what each permission unlocks
- `spec/package.md`: the `.fpk` layout and its signature
- `spec/index.md`: the update index on git.firka.app
- `spec/dart-guests.md`: why plugins can't be written in Dart yet
- `rust/firka-plugin/`: the Rust guest SDK
