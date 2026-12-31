# Flutter SDK

The project uses a pinned Flutter SDK, the `.flutter` git submodule. How to get it, put it on PATH and initialize it: [FLUTTER_SDK_en.md](FLUTTER_SDK_en.md).

```shell
$ git submodule update --init --recursive
$ export PATH="$PWD/.flutter/bin:$PATH"
```

# Rust and the built-in plugins

The plugin runtime is Rust, and the built-in plugins (KRÉTA) are built from two repos that sit next to this one. Install Rust through [rustup](https://rustup.rs) and [cargo-ndk](https://github.com/bbqsrc/cargo-ndk), then:

```shell
$ rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-android wasm32-wasip2
$ cargo install cargo-ndk
$ cd ..
$ git clone --branch dev https://git.firka.app/firka/plugins.git
$ git clone https://git.firka.app/firka/kreta_api.git
```

The Android build packs the plugins on its own. A release build signs them too and needs the plugin signing key in `secrets/` (see [secrets/README_en.md](secrets/README_en.md)); a debug build signs them with the dev key.

# Keystore

[Secrets documentation](secrets/README.md)

# Generating files

Generating Flutter l10n and other files

```shell
$ cd firka # or firka_wear
$ dart run scripts/codegen.dart
```

# Android debug build

The dev build does not require using a keystore
```shell
$ cd firka
$ flutter build apk --debug --target-platform android-arm,android-arm64,android-x64
```

# Android release build

The release build requires using a keystore.

## Building the release appbundle (firka and firka_wear)

```shell
$ ./build.sh
```
