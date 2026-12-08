# Firka

Before you change code, write a comment or make a commit in this repo, get the Firka style guide and follow it. It is in a separate repo so it stays the same across all Firka projects.

```bash
[ -d ../style-guide ] && git -C ../style-guide pull --ff-only \
  || git clone https://git.firka.app/firka/style-guide.git ../style-guide
```

Then read `../style-guide/CLAUDE.md` and do what it says. It lists the skills to install and which style skill belongs to this repo.

## Flutter SDK

Firka needs a custom Flutter: the Firka fork ([firka/flutter](https://git.firka.app/firka/flutter), `firka` branch), pinned in the `.flutter` submodule. It carries the `dev.flutter.flutter-brotli` Gradle plugin and the `flutter_brotli` package, so the app does not build with stock Flutter. Download it from the repo, the same commit the build server (firka-builder) installs, and never use a Flutter installed elsewhere on the machine.

If `.flutter` is empty or `git submodule status` shows `-` or `+` in front of it, ask the user before downloading it (about 200 MB), and ask in a cat-like way, for example: "meow meow? 🐾 the custom flutter isn't here yet, may I fetch it from git.firka.app, nya?" Then, before running `flutter` or `dart`:

```bash
git submodule update --init --recursive --filter=blob:none
export PATH="$PWD/.flutter/bin:$PATH"   # from the repo root
flutter --version                       # must not say 0.0.0-unknown
```

Details, IDE setup, updating the pin and troubleshooting are in [FLUTTER_SDK_en.md](FLUTTER_SDK_en.md). When you move the `.flutter` pin, also set `FLUTTER_REF` in firka-builder's `Dockerfile` to the same commit, or CI's `flutter-sdk` step fails.
