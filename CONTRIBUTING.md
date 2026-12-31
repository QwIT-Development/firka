# Flutter SDK

A projekt egy rögzített Flutter SDK-t használ, ami a `.flutter` git submodule-ban van. Letöltése, a PATH beállítása és az inicializálás: [FLUTTER_SDK.md](FLUTTER_SDK.md).

```shell
$ git submodule update --init --recursive
$ export PATH="$PWD/.flutter/bin:$PATH"
```

# Rust és a beépített pluginok

A plugin futtatókörnyezet Rustban készül, a beépített pluginok (KRÉTA) pedig két, ez mellé klónozott repóból épülnek. Telepítsd a Rustot a [rustup](https://rustup.rs)-pal és a [cargo-ndk](https://github.com/bbqsrc/cargo-ndk)-t, majd:

```shell
$ rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-android wasm32-wasip2
$ cargo install cargo-ndk
$ cd ..
$ git clone --branch dev https://git.firka.app/firka/plugins.git
$ git clone https://git.firka.app/firka/kreta_api.git
```

Az Android build magától becsomagolja a pluginokat. A release build alá is írja őket, ehhez kell a plugin aláíró kulcs a `secrets/` mappában (lásd [secrets/README.md](secrets/README.md)); a debug build a fejlesztői kulccsal írja alá.

# Keystore

[Secrets dokumentáció](secrets/README.md)

# Fileok generálása

Flutter l10n és egyéb fileok generálása

```shell
$ cd firka # vagy firka_wear
$ dart run scripts/codegen.dart
```

# Android debug build

A dev buildhez nem közelező keystore használata
```shell
$ cd firka
$ Flutter build apk --debug --target-platform android-arm,android-arm64,android-x64
```

# Android release build

A release buildhez közelező egy keystore használata.

## Release appbundle buildelése (firka és firka_wear)

```shell
$ ./build.sh
```