# .fpk packages

A zip file:

```
firka-plugin.toml
plugin.wasm
l10n/<lang>.json          flat {"key": "text"}
assets/...                optional
META-INF/files.sha512
META-INF/signature.bin
META-INF/signer.pem
```

- `files.sha512` lists every file outside `META-INF/` as `<hex sha512>  <path>`, one per
  line, sorted by path, ending in a newline. It must list exactly the files in the zip.
- `signature.bin` is an `id-MLDSA65-Ed25519-SHA512` (RFC 10073, OID 1.3.6.1.5.5.7.6.48)
  signature over the bytes of `files.sha512`, with an empty context.
- `signer.pem` holds the signing certificate first, then any intermediates, but not the
  root.

## Algorithms

Every signature must be a post-quantum hybrid. The runtime keeps a fixed list of supported
algorithms and holds only PQ/classical composites; it rejects classical-only (Ed25519,
ECDSA, RSA) and PQ-only (plain ML-DSA, SLH-DSA) signatures and keys. The list:

| algorithm | OID |
|---|---|
| id-MLDSA65-Ed25519-SHA512 | 1.3.6.1.5.5.7.6.48 |

Each certificate's signature algorithm and public key algorithm must be on it, and so must
the signer key that makes `signature.bin` and the index signature. Adding an algorithm means
a new app release.

## Trust

Every certificate is X.509 v3. The chain ends at the
Firka Root CA, whose SHA-256 is built into the runtime. Issuers need `basicConstraints
CA=true`, the signer needs the `codeSigning` extended key usage, and every certificate must
be valid at the time of the check.

Debug builds also trust the Firka Dev Root, whose key is in the repository for tests.

## Publishing

CI (`.woodpecker.yml`, `publish-plugins`) uploads each built-in plugin version once, to the
generic package `plugin-<id>`, version `<semver>`, file `<id>-<version>.fpk`, signed with the
release signer. It then rebuilds the update index and replaces the three files of the package
`firka-plugins`, version `index`. A version's files cannot be replaced on the registry, so a
fixed build needs a new version.

The plugins repo's `dev`, `beta` and `main` branches match the app's, and the app's CI builds
the plugins from the branch with its own name. That branch sets the version's release line in
the index (see [index.md](index.md)). To release a version to a more stable line, merge the
plugins repo first, then the app.

Release builds read the signer from `secrets/plugin-signer.key.pem` and `secrets/plugin-chain.pem`,
which git ignores. CI writes both files from two secrets, each the file's content in base64:

| secret | content |
|---|---|
| `plugin_signing_key` | the signer's private key, PEM |
| `plugin_signing_chain` | `signer.pem` followed by the intermediates, PEM, without the root |
