# Firka

Before you change code, write a comment or make a commit in this repo, get the Firka style guide and follow it. It is in a separate repo so it stays the same across all Firka projects.

```bash
[ -d ../style-guide ] && git -C ../style-guide pull --ff-only \
  || git clone https://git.firka.app/firka/style-guide.git ../style-guide
```

Then read `../style-guide/CLAUDE.md` and do what it says. It lists the skills to install and which style skill belongs to this repo.

## Flutter SDK

Use the Flutter SDK pinned in the `.flutter` submodule, never a Flutter installed elsewhere on the machine. Before running `flutter` or `dart`:

```bash
git submodule update --init --recursive --filter=blob:none
export PATH="$PWD/.flutter/bin:$PATH"   # from the repo root
flutter --version                       # must not say 0.0.0-unknown
```

Details, IDE setup, updating the pin and troubleshooting are in [FLUTTER_SDK_en.md](FLUTTER_SDK_en.md). When you move the `.flutter` pin, also set `FLUTTER_REF` in firka-builder's `Dockerfile` to the same commit, or CI's `flutter-sdk` step fails.
