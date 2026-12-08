# Flutter SDK

A projekt egy rögzített Flutter SDK-t használ, ami a `.flutter` git submodule-ban van. Letöltése, a PATH beállítása és az inicializálás: [FLUTTER_SDK.md](FLUTTER_SDK.md).

```shell
$ git submodule update --init --recursive
$ export PATH="$PWD/.flutter/bin:$PATH"
```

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