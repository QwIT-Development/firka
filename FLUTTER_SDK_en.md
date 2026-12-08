# The pinned Flutter SDK

| <sub>HU</sub> [Magyar](FLUTTER_SDK.md) | <sub>EN</sub> [English](FLUTTER_SDK_en.md) |
|----------------------------------------|--------------------------------------------|

Firka does not build with a Flutter you install yourself. The repo pins Firka's own Flutter fork ([firka/flutter](https://git.firka.app/firka/flutter), branch `firka`) as a git submodule in `.flutter`, and every build uses that exact commit. The fork contains the `dev.flutter.flutter-brotli` Gradle plugin and the `flutter_brotli` package that release builds need, so an upstream Flutter cannot build Firka.

## 1. Get the SDK

When cloning:

```shell
$ git clone --recurse-submodules https://git.firka.app/firka/firka.git
```

In an existing clone, or after a `git pull` that moved the pin:

```shell
$ git submodule update --init --recursive
```

The fork's full history is about 2.9 GB. To download only what is needed (about 200 MB), leave out the history's file contents:

```shell
$ git submodule update --init --recursive --filter=blob:none
```

Do not use `--depth 1`. Flutter reads its version from the git tags, and without them it reports `0.0.0-unknown` and `flutter pub get` fails.

Check which commit you are on:

```shell
$ git submodule status
```

A `+` at the start of the line means `.flutter` is not on the pinned commit. `git submodule update --init --recursive` puts it back.

## 2. Put it on PATH

Use `.flutter/bin` instead of any other Flutter on the machine. From the repo root:

```shell
# bash / zsh
$ export PATH="$PWD/.flutter/bin:$PATH"

# fish
$ set -x PATH $PWD/.flutter/bin $PATH
```

```powershell
# PowerShell
PS> $env:PATH = "$PWD\.flutter\bin;$env:PATH"
```

This only lasts for the current terminal. Check that the right one is used:

```shell
$ which flutter   # should be <repo>/.flutter/bin/flutter
$ flutter --version
```

`build.sh` and `build.ps1` set the PATH themselves, so they need no extra step.

### IDEs

- **Android Studio / IntelliJ:** Settings → Languages & Frameworks → Flutter → Flutter SDK path: `<repo>/.flutter`.
- **VS Code:** in `.vscode/settings.json`, `"dart.flutterSdkPath": "${workspaceFolder}/.flutter"`.

The `flutter` tool writes its own path into `firka/android/local.properties` (`flutter.sdk=`) on every `flutter pub get` or build. If Gradle still finds an old Flutter, run `flutter pub get` once with the pinned SDK.

## 3. Initialize it

The SDK needs no compiling. On the first run the `flutter` tool:

- downloads the Dart SDK and the prebuilt engine for the pinned engine version into `.flutter/bin/cache`,
- builds the `flutter` tool itself.

This takes a few minutes once. To do it up front, including the Android artifacts:

```shell
$ flutter precache --android
$ flutter doctor
```

The Gradle plugins (`dev.flutter.flutter-gradle-plugin`, `dev.flutter.flutter-brotli`) are compiled from `.flutter/packages/flutter_tools/gradle` by the first Android build. That build needs internet access for Maven.

After the pin moves, the first run rebuilds the tool and downloads a new engine if needed, without any extra step.

## 4. Build the app

```shell
$ cd firka   # or firka_wear
$ flutter pub get
$ dart run scripts/codegen.dart
$ dart run build_runner build --delete-conflicting-outputs   # settings_schema.gen.dart
$ flutter build apk --debug
```

Release builds (`./build.sh`) also need the Android NDK version Flutter asks for. Gradle installs it if the SDK licenses are accepted.

## 5. Updating the pin

Only when the SDK itself has to change, for example to bring in a new commit of the fork:

```shell
$ git -C .flutter fetch origin
$ git -C .flutter checkout <commit>   # usually origin/firka
$ git add .flutter
$ git commit -m "chore: update .flutter"
```

Push the fork commit first, otherwise nobody else (and CI) can fetch it.

CI does not clone `.flutter`. The [firka-builder](https://git.firka.app/firka/firka-builder) image ships the SDK at the commit in its `FLUTTER_REF` (in the `Dockerfile`), and CI's `flutter-sdk` step fails if that differs from the pin. So after updating the pin, set `FLUTTER_REF` in firka-builder to the same commit and let its pipeline publish a new image.

## Troubleshooting

| Problem | Fix |
|---|---|
| `flutter --version` says `0.0.0-unknown` | The tags are missing: `git -C .flutter fetch --tags origin` |
| `version solving failed … Flutter SDK version` | Same, or another Flutter is on PATH: check `which flutter` |
| `Waiting for another flutter command to release the startup lock` | Another `flutter` is running (often the IDE). Wait, or close it |
| The tool or engine download is broken | Delete `.flutter/bin/cache` and run `flutter --version` again |
| `git status` shows `.flutter` as modified | It is not on the pinned commit, or there are local changes in it: `git submodule update --init --recursive` (local changes in `.flutter` are lost) |
