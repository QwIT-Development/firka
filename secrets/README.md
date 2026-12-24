# Hogyan hozz létre upload-keystore-t flutterhez?

ha ezt olvasod, akkor valószínűleg szeretnéd a refilc appot build-elni. ha bármi kérdésed lenne, nyugodtan keress minket discordon, vagy akár emailben is!

## 1. keystore létrehozása (v3/v4 aláíráshoz, EC kulccsal)

először, nyiss egy terminált ebben a mappában és futtasd ezt a parancsot:

```sh
keytool -genkeypair -v \
  -keystore upload-keystore.jks \
  -keyalg EC -keysize 256 -validity 10000 \
  -alias upload
```

ezután meg kell adnod néhány adatot:
- egy jelszót a keystore-hoz (ezt jegyezd meg!)
- nevedet, szervezeted nevét (nyugodtan hagyhatod alapértelmezetten)
- egy második jelszót az „upload” aliashoz (ajánlott az előzőt használni)

ha minden jól megy, egy `upload-keystore.jks` fájl létrejön.

## 3. keystore.properties létrehozása

hozz létre egy új fájlt `keystore.properties` néven, és írd bele a következőt:

```properties
storeFile=upload-keystore.jks
storePassword=password
keyPassword=password
keyAlias=upload
```

cseréld ki a `password` részeket, természetesen a választott jelszavadra.
## plugin aláíró kulcs

a release build aláírja a beépített pluginokat. az aláíró fájljait tedd ide, a git nem követi őket:

| fájl | tartalom |
|---|---|
| `plugin-signer.key.pem` | az aláíró privát kulcsa |
| `plugin-chain.pem` | az aláíró tanúsítványa és a köztes tanúsítványok, a gyökér nélkül |

a láncnak a Firka Root CA-nál kell végződnie (`firka_plugin_core/crates/runtime/certs/root.pem`).
a fájlokat a fejlesztőktől kérd el. a debug buildhez nem kellenek.

a CI a `plugin_signing_key` és `plugin_signing_chain` secretekből írja meg a két fájlt.
a secret értéke a fájl tartalma base64-ben:

```sh
base64 -w0 plugin-signer.key.pem
base64 -w0 plugin-chain.pem
```
