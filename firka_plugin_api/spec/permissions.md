# Permissions

A plugin lists permissions in `[permissions]`. Required ones are granted together at install,
or the install is cancelled. Optional sensitive ones get a switch each, off by default;
optional non-sensitive ones are granted at install. Anything granted can be taken back in
Settings → Plugins; taking back a required one turns the plugin off.

Built-in plugins (shipped inside the app) get every permission their manifest lists,
required and optional, without a prompt. This holds at first start and on every update,
including updates that add permissions. The user can still take back optional ones.

An update of a downloaded plugin that asks for a permission the user has not granted waits
for approval instead of installing.

| permission | unlocks | sensitive |
|---|---|---|
| `backend.provide` | the `backend` export becomes a school backend | no |
| `net.http` | `http`, https only, to `[net].hosts` | yes |
| `notifications.post` | `notifications` | yes |
| `hook.app-start` | `on-app-start` | no |
| `hook.app-lifecycle` | `on-app-lifecycle` | no |
| `hook.notification-check` | `on-notification-check`, also in background runs | yes |
| `hook.data-synced` | `on-data-synced` | no |
| `hook.account` | `on-account-added`, `on-account-removed` | no |
| `ui.screen` | `[[screens]]` in the navigation | yes |
| `ui.home-card` | `home-cards` on the home screen | no |
| `ui.sheet` | `show-sheet`, `show-popup` | no |
| `ui.toast` | `toast` | no |
| `ui.canvas` | `canvas` nodes | yes |
| `accounts.read` | `accounts.all` | yes |
| `data.read.<kind>` | `school-data` getters of that kind | yes |
| `data.write.<kind>` | `school-data` upserts and deletes of that kind | yes |
| `share.read:<id>/<collection>` | reading a collection another plugin shares | yes |
| `share.write:<id>/<collection>` | writing it | yes |

`<kind>` is one of `student`, `class-groups`, `grades`, `lessons`, `homework`, `tests`,
`omissions`, `messages`, `subjects`, `class-averages`.

Always there, without a permission: `log`, `settings`, `permissions`, `i18n`, `storage` on the plugin's own
collections, `on-setting-changed`, `on-permissions-changed`, and the WASI clocks, random, stdout and stderr.

## Checking and asking at run time

`permissions.granted()` and `permissions.has(p)` return what the plugin holds now. Grants
change while it runs, and `on-permissions-changed` reports each change.
`permissions.request(p)` shows the consent sheet for an optional permission the manifest
declares and returns whether it ends up granted. It never asks in headless runs, and
never asks for a permission missing from the manifest.

## Enforcement

Every plugin instance gets its own linker. A gated interface is linked either to the real
host code or to a stand-in whose every call returns `permission-denied("<permission>")`, so
a plugin built against the whole world still starts. `data.*` and `share.*` are checked on
each call. `http` checks the URL before the mock-server rewrite. The host calls hook, home
card and backend exports only when their permission is granted, and renders only screens
and sheets the manifest declares.
