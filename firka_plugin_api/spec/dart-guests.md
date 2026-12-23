# Dart guests

Plugins are WebAssembly components, so for now they are written in Rust (or any language
that targets `wasm32-wasip2`). The manifest value `abi = "dart-bridge"` is reserved for Dart
guests; the runtime refuses it.

## Why not yet

A spike against Dart 3.15 (Firka's Flutter fork) ran a `dart2wasm --standalone` module in
the runtime's wasmtime 52 with `wasm_gc`, `wasm_function_references` and `wasm_exceptions`
on, on x86_64 and the Android emulator. It is not usable for plugins:

- **No public import mechanism.** `@pragma('wasm:import')` is rejected in user code. It works
  only by calling the dart2wasm snapshot with `--enable-experimental-wasm-interop` and
  importing the private `dart:_wasm`, and imports then take raw wasm types: a `String`
  cannot be passed to the host.
- **An unstable embedder.** A module imports up to about 90 `dart.*` functions (host-side
  strings, string buffers, RegExp, number formatting, timers, weak references, finalizers).
  Several need exact JavaScript semantics, and the compiler warns that the set may change
  in any SDK release, so every Flutter fork bump could break the host.
- **No armv7.** Pulley, the interpreter used on 32-bit ARM, has no GC or exception opcodes.
- **Startup.** Compiling a 150 KB module takes about 300 ms without the compile cache.

## When to try again

When the Dart SDK ships a standalone wasm target that is not experimental, with a public
way to declare imports and a stable import list.
