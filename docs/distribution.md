# Distribution

## Channels

| Channel | What ships | Hook included? |
| --- | --- | --- |
| GitHub release | `omarchy-theme.koplugin.zip` + source repo | no (in repo) |
| Clone + `install.sh` | plugin and hook | yes |
| KOReader AppStore | `omarchy-theme.koplugin.zip` | no → `colors.toml` fallback |
| AUR (optional) | hook + plugin payload under `/usr/share` | yes, via explicit install command |

## Pre-publish checklist

- [x] GPL-3.0-or-later `LICENSE` in the repo.
- [x] `SECURITY.md` with data-touched table and reporting channel.
- [x] CI runs Lua + hook tests and builds the zip
      (`.github/workflows/tests.yml`).
- [x] No personal paths, secrets or generated files tracked
      (`grep -rIn '/home/' .` is clean).
- [x] Plugin version set in `_meta.lua`.
- [ ] Replace `OWNER` in the README clone URL.
- [ ] Add screenshots (light/dark page, file manager, menu).
- [ ] Tag `v1.0.0` and attach `omarchy-theme.koplugin.zip`.
- [ ] Publish with topics `koreader-plugin`, `omarchy`, `omarchy-theme`.

## GitHub

* Public repo `omarchy-koreader-theme`.
* Topics: `koreader-plugin`, `omarchy`, `omarchy-theme`, `eink`, `koreader`.
* Release assets: `omarchy-theme.koplugin.zip` built by `dist/package.sh`,
  plus `install.sh`/`uninstall.sh` for source users.
* `_meta.lua` lives inside `omarchy-theme.koplugin/`; the zip root is the
  plugin directory, matching how other KOReader plugins are packaged.

## KOReader AppStore

Publish the zip asset and point the AppStore entry at it. Users who install
this way get the `colors.toml` fallback, because the Omarchy hook is not part
of the zip. The plugin menu shows the source so this is not silent.

## Not eligible: plugins.omarchy.org

`plugins.omarchy.org` only accepts QML plugins that run inside
`omarchy-shell` (`bar`, `bar-widget`, `menu`, `overlay`, `panel`, `service`).
This project is a Lua plugin that runs inside KOReader, so it cannot be
published there. Distribution stays on GitHub and the KOReader AppStore.

## AUR (optional)

Package name suggestion: `omarchy-koreader-theme-git`.

Pacman installs files under `/usr/share/omarchy-koreader-theme/`; it must not
write to `$HOME`. The package prints a post-install message telling the user
to run the bundled install command to copy the plugin and hook into their
home directory.
