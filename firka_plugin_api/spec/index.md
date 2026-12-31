# Update index

Gitea lists packages only with a token, but downloads are public, so Firka publishes its own
index as the generic package `firka-plugins`, version `index`:

```
https://git.firka.app/api/packages/firka/generic/firka-plugins/index/index.json
https://git.firka.app/api/packages/firka/generic/firka-plugins/index/index.json.sig
https://git.firka.app/api/packages/firka/generic/firka-plugins/index/index.pem
```

`index.json.sig` and `index.pem` work like `signature.bin` and `signer.pem` in a package.

```json
{
  "format": 1,
  "sequence": 42,
  "generated": "2027-01-02T10:00:00Z",
  "plugins": [
    {
      "id": "app.firka.kreta_student",
      "category": "platform",
      "versions": [
        {
          "version": "1.0.1",
          "api": "1.0",
          "min-app": "1.4.0",
          "release": "stable",
          "size": 812345,
          "sha512": "<hex>",
          "url": "https://git.firka.app/api/packages/firka/generic/plugin-app.firka.kreta_student/1.0.1/app.firka.kreta_student-1.0.1.fpk"
        }
      ]
    }
  ]
}
```

- `sequence` goes up with every publish. The app remembers the highest one it has seen and
  ignores an index with a lower one.
- `release` is the version's release line: `bleeding-edge`, `beta` or `stable`, from least to
  most stable. A version without it is `bleeding-edge`.
- The app takes versions from its own release line and from more stable ones: a stable app
  only `stable`, a beta app `beta` and `stable`, a bleeding-edge app all of them. Of those it
  picks the highest version whose `api` and `min-app` it supports.
- Moving a version to a more stable line changes only its `release` and raises `sequence`;
  the package is not uploaded again.
- Each version is uploaded as the generic package `plugin-<id>`, version `<version>`.
- A Gitea file cannot be overwritten, so publishing deletes the three index files and
  uploads them again. An app that checks in between sees no index and tries later.
