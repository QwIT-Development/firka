# Flutter installieren

Die Dokumentation zur Installation von Flutter findest du [hier](https://docs.flutter.dev/get-started/install).
Das Projekt verwendet derzeit das Flutter SDK 3.41.2.

# Rust und die eingebauten Plugins

Die Plugin-Laufzeit ist in Rust geschrieben, und die eingebauten Plugins (KRÉTA) werden aus zwei Repos gebaut, die neben diesem liegen. Installiere Rust über [rustup](https://rustup.rs) und [cargo-ndk](https://github.com/bbqsrc/cargo-ndk), dann:

```shell
$ rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-android wasm32-wasip2
$ cargo install cargo-ndk
$ cd ..
$ git clone --branch dev https://git.firka.app/firka/plugins.git
$ git clone https://git.firka.app/firka/kreta_api.git
```

Der Android-Build packt die Plugins selbst. Ein Release-Build signiert sie auch und braucht den Plugin-Signaturschlüssel in `secrets/` (siehe [secrets/README_en.md](secrets/README_en.md)); ein Debug-Build signiert sie mit dem Entwicklerschlüssel.

# Keystore

[Dokumentation zu Secrets](secrets/README.md)

# Dateien generieren

Flutter-L10N-Dateien und andere Dateien generieren

```shell
$ cd firka # oder firka_wear
$ dart run scripts/codegen.dart
```

# Android-Debug-Build

Für den Dev-Build ist kein Keystore erforderlich
```shell
$ cd firka
$ flutter build apk --debug --target-platform android-arm,android-arm64,android-x64
```

# Android-Release-Build

Der Release-Build erfordert die Verwendung eines Keystores.

## Erstellen des Release-Appbundles (firka und firka_wear)

```shell
$ ./build.sh
```
