# Security policy

## Scope

This project runs two pieces of code:

* `theme-set.d/50-koreader.sh`, executed by Omarchy on every theme change.
* `omarchy-theme.koplugin`, executed inside KOReader.

Both run as your user. Neither uses `sudo`, opens a socket, or spawns a
network client.

## Data touched

| Path | Access | Content |
| --- | --- | --- |
| `~/.local/state/omarchy/current/theme/colors.toml` | read | active palette |
| `~/.local/state/omarchy/current/theme.name` | read | theme slug |
| `~/.local/state/omarchy/current/theme.generation` | read | change counter |
| `<koreader-data>/omarchy-theme.json` | write (hook) | generated palette, `0600`, atomic |
| `<koreader-data>/omarchy-theme.state` | write (plugin) | previous night-mode flag |
| `~/.config/omarchy/hooks/theme-set.d/50-koreader.sh` | install | hook copy |
| `<koreader-data>/plugins/omarchy-theme.koplugin/` | install | plugin copy |

The plugin does **not** read books, dictionaries, history, statistics or
network state. `uninstall.sh` reads and edits `settings.reader.lua` only to
remove the keys the plugin added and restore `night_mode`; it creates a
timestamped `0600` backup first.

## Hardening

* `omarchy-theme.json` is decoded with LuaJSON. It is never loaded as Lua.
* Payloads over 64 KiB are ignored.
* Every colour must normalise to `#rrggbb`; other types are discarded.
* `name`/`mode` are truncated to short strings before display.
* Hook output is built with `jq --arg` (no shell interpolation) and written
  with `mktemp` + `mv`.
* Install/uninstall refuse empty or `/` targets and never use `sudo`.

## Known behaviour

The plugin records your current `night_mode` once and switches it off, because
night mode inverts the whole framebuffer and conflicts with direct palette
colours. `uninstall.sh` restores the recorded value.

## Reporting a vulnerability

Open a GitHub Security Advisory on the repository (Security → Advisories) or
email the maintainer listed in the repository profile. Please do not open a
public issue for a security problem. Expect an initial reply within 7 days.
