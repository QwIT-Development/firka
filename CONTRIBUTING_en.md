# Flutter SDK

The project uses a pinned Flutter SDK, the `.flutter` git submodule. How to get it, put it on PATH and initialize it: [FLUTTER_SDK_en.md](FLUTTER_SDK_en.md).

```shell
$ git submodule update --init --recursive
$ export PATH="$PWD/.flutter/bin:$PATH"
```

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
