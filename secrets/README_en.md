# How to create an upload keystore for Flutter

If you're reading this, you probably want to build the app for release. If you have any questions, reach out on Discord or by email!

## 1. Create the keystore (for v3/v4 signing, EC key)

Open a terminal in this folder and run:

```sh
keytool -genkeypair -v \
  -keystore upload-keystore.jks \
  -keyalg EC -keysize 256 -validity 10000 \
  -alias upload
```

You will be prompted for:
- A password for the keystore
- Your name, organization name (defaults are fine)
- A second password for the „upload” alias (recommended: same as above)

When done, an `upload-keystore.jks` file will be created.

## 2. Create keystore.properties

Create a new file named `keystore.properties` with:

```properties
storeFile=upload-keystore.jks
storePassword=password
keyPassword=password
keyAlias=upload
```

Replace the `password` values with your chosen password(s).
## Plugin signing key

Release builds sign the built-in plugins. Put the signer's files here; git ignores them:

| file | content |
|---|---|
| `plugin-signer.key.pem` | the signer's private key |
| `plugin-chain.pem` | the signer's certificate and the intermediates, without the root |

The chain must end at the Firka Root CA (`firka_plugin_core/crates/runtime/certs/root.pem`).
Ask the maintainers for the files. Debug builds don't need them.

CI writes both files from the `plugin_signing_key` and `plugin_signing_chain` secrets.
To set a secret, paste the file's content in base64:

```sh
base64 -w0 plugin-signer.key.pem
base64 -w0 plugin-chain.pem
```
