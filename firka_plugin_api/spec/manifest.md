# firka-plugin.toml

Every plugin package has one manifest at its root. Unknown keys are an error, and so is a
section or permission without its pair (`[net]` without `net.http`, `[[screens]]` without
`ui.screen`, `[backend]` without `backend.provide`, and the other way round).

Text values starting with `@` are keys into `l10n/<lang>.json`; other text is shown as is.

```toml
[plugin]
id = "app.firka.kreta_student"   # ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*){2,}$
name = "@plugin.name"
description = "@plugin.description"   # optional
version = "1.0.0"                # semver
api = "1.0"                      # firka:plugin major.minor it was built against
min-app = "1.4.0"                # lowest Firka version, without the +build part
category = "platform"            # platform | feature | integration | appearance | tool
abi = "component"                # component; dart-bridge is reserved, see dart-guests.md
entry = "plugin.wasm"
icon = "assets/icon.png"         # optional
default-locale = "hu"
memory-mb = 64                   # optional, default 64, at most 256

[permissions]
required = ["backend.provide", "net.http"]
optional = ["ui.home-card"]

[net]
hosts = ["*.e-kreta.hu", "idp.e-kreta.hu"]   # exact host, or *. for any subdomain

[backend]
id = "kreta"                     # stored with every account, never change it
display-name = "e-KRÉTA"
lesson-chunk-days = 14
login = ["web", "password"]
legacy-cache-salt = true         # optional; keeps cache keys of accounts made before plugins

[[platforms]]
id = "kreta_student"
name = "@platforms.kreta_student"
icon = "assets/kreta.png"        # optional
subs = []                        # optional, [{ id = "ELTE", name = "@x" }]

[[settings]]
key = "show_dkt"                 # ^[a-z][a-z0-9_]{0,63}$
type = "bool"                    # bool | int | double | enum | string | color
default = true
label = "@settings.show_dkt"
subtitle = "@settings.show_dkt_sub"   # optional
group = "@settings.group.display"     # optional
# int, double: min, max, step (optional)
# enum: options = [{ value = "a", label = "@x" }]
# color: default is "#AARRGGBB"

[[screens]]
id = "dkt"
title = "@screens.dkt"
icon = "majesticons:book-open"

[[collections]]
name = "notes"                   # ^[a-z][a-z0-9_]{0,63}$
version = 1
per-account = true
reset = false                    # true drops the stored rows when a field changes type
fields = [
  { name = "title", type = "string" },
  { name = "due", type = "timestamp", optional = true },
  { name = "subject_uid", type = "string", indexed = true },
  { name = "parent", type = "ref", to = "notes", optional = true },
]
share = { read = true, write = false }
```

## Categories

`category` groups plugins in Settings → Plugins and in the update index.

| category | for |
|---|---|
| platform | school systems Firka logs in to; must request `backend.provide` |
| feature | new screens, cards and tools on top of the school data |
| integration | links to outside services: calendars, other apps, web services |
| appearance | looks only: home cards, widgets, styling |
| tool | helpers that work in the background, like exports and reminders |

`backend.provide` is allowed only in `platform` plugins, and every `platform` plugin must
request it.

## Platforms

A platform is a school system an account lives on; a sub-platform is one instance of it,
such as one university's Neptun. Platform ids match `^[a-z][a-z0-9_]{0,63}$`, sub-platform
ids `^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}$`. An account is always on a leaf: `<platform>/<sub>`
when the platform has sub-platforms, otherwise `<platform>`.

**`platform` plugins** list what they provide, and must list at least one. Each platform
needs a `name`, may have an `icon`, and lists its sub-platforms under `subs`, each with a
`name`. Names are shown on the login screen and may be `@key`s, so they are translated
like every other label. The login screen merges the platforms of every platform plugin:

```
KRÉTA Diákoknak
KRÉTA Tanároknak
Neptun
    BME
    DUE
    ELTE
```

The backend gets the picked leaf in `web-login-start-url`, `web-login-complete` and
`password-login`, and must return a session on one of its own leaves. Two installed
plugins may not provide the same platform id.

```toml
# kreta_student
[[platforms]]
id = "kreta_student"
name = "@platforms.kreta_student"     # "KRÉTA Diákoknak"
icon = "assets/kreta.png"

# a Neptun plugin
[[platforms]]
id = "neptun"
name = "Neptun"
subs = [
  { id = "BME", name = "@platforms.bme" },
  { id = "DUE", name = "@platforms.due" },
  { id = "ELTE", name = "@platforms.elte" },
]
```

**Other plugins** list the platforms they work with, by id only. A platform id covers all
of its sub-platforms (`neptun` covers `neptun/ELTE`); a leaf covers only itself. A plugin
with no `[[platforms]]` works with every platform. The app runs a plugin's hooks, cards and
screens only for accounts on a platform it covers.

```toml
# a feature plugin for KRÉTA students and ELTE only
[[platforms]]
id = "kreta_student"

[[platforms]]
id = "neptun/ELTE"
```

## Compatibility

The host runs a plugin when the plugin's `api` major equals the host's and its minor is not
higher. Firka 1.4 hosts `1.0`.

## Settings

Settings need no permission. A plugin reads and writes only its own keys, through the
`settings` interface; values are checked against `type` (and `min`, `max`, `options`). The
app shows them on the plugin's page under Settings → Plugins, grouped by `group`.

## Collections

A collection is a typed table the plugin owns. Field types:

| type | value case |
|---|---|
| string | `str` |
| int | `int` |
| double | `float` |
| bool | `boolean` |
| timestamp | `time` |
| bytes | `bytes` |
| json | `json` |
| ref | `str`, the key of a row in `to` |

Raising `version` may add fields. Removed fields stay stored but are no longer returned.
Changing a field's type needs `reset = true`. `per-account` rows carry the account key they
were written for and `find` filters by it.

`share` says what other plugins may ask for, through
`share.read:<id>/<collection>` and `share.write:<id>/<collection>`.
