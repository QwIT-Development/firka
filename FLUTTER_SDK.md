# A rögzített Flutter SDK

| <sub>HU</sub> [Magyar](FLUTTER_SDK.md) | <sub>EN</sub> [English](FLUTTER_SDK_en.md) |
|----------------------------------------|--------------------------------------------|

A Firka nem egy saját magad által telepített Flutterrel buildel. A repó a Firka saját Flutter forkját ([firka/flutter](https://git.firka.app/firka/flutter), `firka` branch) git submodule-ként rögzíti a `.flutter` mappában, és minden build pontosan ezt a commitot használja. A forkban van a `dev.flutter.flutter-brotli` Gradle plugin és a `flutter_brotli` csomag, amelyek nélkül a release build nem működik, ezért a hivatalos Flutterrel a Firka nem buildelhető.

## 1. Az SDK letöltése

Klónozáskor:

```shell
$ git clone --recurse-submodules https://git.firka.app/firka/firka.git
```

Meglévő klónban, vagy ha egy `git pull` után a rögzített commit megváltozott:

```shell
$ git submodule update --init --recursive
```

A teljes flutter sdk kb. 2.9 GB. Ha csak a szükséges részt akarod letölteni (kb. 200 MB), hagyd ki a git history-t:

```shell
$ git submodule update --init --recursive --filter=blob:none
```

A `--depth 1` flaget ne használd. A Flutter a verzióját a git tagekből olvassa ki, ezek nélkül `0.0.0-unknown` verziót fog vissza adni, és a `flutter pub get` nem fog működni.

Hogy melyik commiton vagy:

```shell
$ git submodule status
```

Ha a sor elején `+` van, a `.flutter` nem a rögzített commiton van. A `git submodule update --init --recursive`val tudod visszaállítani alap állapotba.

## 2. Hozzáadás a PATH-hoz

A gépen lévő bármely más Flutter helyett a `.flutter/bin` legyen használatban. A repó gyökeréből:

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

Ez csak az aktuális terminálban érvényes. Ellenőrzés:

```shell
$ which flutter   # <repó>/.flutter/bin/flutter legyen
$ flutter --version
```

A `build.sh` és a `build.ps1` maguk állítják be a PATH-t, ezekhez nem kell semmi.

### Fejlesztőkörnyezetek

- **Android Studio / IntelliJ:** Settings → Languages & Frameworks → Flutter → Flutter SDK path: `<repó>/.flutter`.
- **VS Code:** a `.vscode/settings.json` fájlban `"dart.flutterSdkPath": "${workspaceFolder}/.flutter"`.

A `flutter` minden `flutter pub get` vagy build során beírja a saját útvonalát a `firka/android/local.properties` fájlba (`flutter.sdk=`). Ha a Gradle még mindig egy régi Fluttert talál, futtasd le egyszer a `flutter pub get`-et a rögzített SDK-val.

## 3. Inicializálás

Az SDK-t nem kell lefordítani. Az első futáskor a `flutter`:

- letölti a Dart SDK-t és a rögzített engine-verzió előre lefordított engine-jét a `.flutter/bin/cache` mappába,
- lefordítja saját magát (a `flutter` eszközt).

Ez egyszer pár percig tart. Ha előre el akarod intézni, az Android-fájlokkal együtt:

```shell
$ flutter precache --android
$ flutter doctor
```

A Gradle pluginokat (`dev.flutter.flutter-gradle-plugin`, `dev.flutter.flutter-brotli`) az első Android build fordítja le a `.flutter/packages/flutter_tools/gradle` mappából. Ehhez internet kell a Mavenhez.

Ha a rögzített commit megváltozik, az első futás magától újrafordítja az eszközt, és ha kell, letölti az új engine-t.

## 4. Az app buildelése

```shell
$ cd firka   # vagy firka_wear
$ flutter pub get
$ dart run scripts/codegen.dart
$ dart run build_runner build --delete-conflicting-outputs   # settings_schema.gen.dart
$ flutter build apk --debug
```

A release buildhez (`./build.sh`) az Android NDK azon verziója is kell, amit a Flutter kér. Ezt a Gradle telepíti, ha az SDK licencek el vannak fogadva.

## 5. A rögzített commit frissítése

Csak akkor kell, ha magát az SDK-t kell frissíteni, például a fork egy új commitja miatt:

```shell
$ git -C .flutter fetch origin
$ git -C .flutter checkout <commit>   # általában origin/firka
$ git add .flutter
$ git commit -m "chore: update .flutter"
```

Előbb a fork commitját pushold, különben senki (és a CI sem) tudja letölteni.

A CI nem klónozza a `.flutter` mappát. A [firka-builder](https://git.firka.app/firka/firka-builder) image a `Dockerfile`-ban lévő `FLUTTER_REF` commiton tartalmazza az SDK-t, és a CI `flutter-sdk` lépése hibával leáll, ha ez eltér a rögzített committól. Ezért a rögzített commit frissítése után a firka-builderben is állítsd a `FLUTTER_REF`-et ugyanarra a commitra, és várd meg, amíg a pipeline-ja kiadja az új image-et.

## Hibaelhárítás

| Probléma | Megoldás |
|---|---|
| A `flutter --version` szerint `0.0.0-unknown` | Hiányoznak a tagek: `git -C .flutter fetch --tags origin` |
| `version solving failed … Flutter SDK version` | Ugyanez, vagy egy másik Flutter van a PATH-ban: nézd meg a `which flutter` kimenetét |
| `Waiting for another flutter command to release the startup lock` | Egy másik `flutter` fut (gyakran a fejlesztőkörnyezet). Várj, vagy zárd be |
| Elromlott az eszköz vagy az engine letöltése | Töröld a `.flutter/bin/cache` mappát, és futtasd újra a `flutter --version`-t |
| A `git status` módosítottnak mutatja a `.flutter`-t | Nem a rögzített commiton van, vagy helyi változtatások vannak benne: `git submodule update --init --recursive` (a `.flutter`-beli helyi változtatások elvesznek) |
