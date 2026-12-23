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
- The app picks the highest version whose `api` and `min-app` it supports.
- Each version is uploaded as the generic package `plugin-<id>`, version `<version>`.
- A Gitea file cannot be overwritten, so publishing deletes the three index files and
  uploads them again. An app that checks in between sees no index and tries later.
