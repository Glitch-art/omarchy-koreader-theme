# Architecture

## Data flow

```
Omarchy theme change
  omarchy-theme-set
    ├─ swap ~/.local/state/omarchy/current/theme (symlink)
    ├─ write ~/.local/state/omarchy/current/theme.generation
    └─ omarchy-hook theme-set <slug>
         └─ ~/.config/omarchy/hooks/theme-set.d/50-koreader.sh
              ├─ reads $STATE_DIR/theme/colors.toml
              ├─ resolves aliases with `omarchy-theme-color --all`
              │   (awk reader when that binary is unavailable)
              └─ writes ~/.config/koreader/omarchy-theme.json
                     mktemp + mv  (atomic)
```

KOReader side:

```
omarchy-theme.koplugin
  main.lua
    init()  → Palette.load() → apply()
    watcher → every 2 s compares theme.generation + JSON mtime
  lib/palette.lua      → JSON (hook) with colors.toml fallback
  lib/palette_core.lua → TOML-lite parser, roles, mix(), contrast()
  lib/page.lua         → cre_background_color + reading CSS
  lib/ui.lua           → widget paintTo patches + ReaderView
  lib/icons.lua        → alpha-mask tinting for monochrome icons
  lib/menu.lua         → status + toggles
```

## The generated JSON contract

`omarchy-theme.json` is the only contract between the hook and the plugin:

| key | meaning |
| --- | --- |
| `name` | theme slug |
| `mode` | `light` / `dark` (from `mode`, else luminance) |
| `paper` | page background (`background`) |
| `ink` | page text (`foreground`) |
| `muted` | secondary text (`muted` / `dark_foreground`) |
| `accent` | links, selections, progress fill (`accent` / `blue`) |
| `selection`, `selection_foreground` | text selection |
| `dark_background`, `lighter_background`, `darker_background` | panel tones |
| `generation` | contents of `theme.generation` |

Rules:

* Only keys present in the theme are written; the plugin derives the rest.
* The file is data, never executable code, so a theme cannot inject Lua.
* `generation` lets the plugin detect a hook that failed or never ran.
* The file lives in KOReader's data dir, which the user owns.

## Security and privacy

* No network, telemetry or analytics anywhere in the hook or plugin.
* The plugin reads only `$HOME/.local/state/omarchy/current/theme*` and its
  own files inside the KOReader data dir.
* `omarchy-theme.json` is pure data, decoded with LuaJSON (no `dofile`).
* `palette.lua` rejects payloads over 64 KiB, type-checks every field, and
  accepts only `#rrggbb`/`0xrrggbb` colour strings. Invalid values fall back
  to `colors.toml` defaults.
* The hook writes atomically (`mktemp` + `mv`) with `0600` permissions.
* `install.sh`/`uninstall.sh` run unprivileged, refuse `/` or empty targets,
  and take a timestamped backup of `settings.reader.lua`.

## Why a hook and not a template

Omarchy supports two native patterns:

* **Templates** (`omarchy-theme-set-templates`) render `*.tpl` into
  `~/.local/state/omarchy/current/theme/<file>` for apps that can include a
  generated file (alacritty, foot).
* **Hooks** (`theme-set.d`) run after the swap for apps that need a custom
  path or format. Dux/Dank Calendar writes `~/.config/dankcal/omarchy-theme.json`
  this way, and the app watches it.

A hook alone cannot repaint a running app; the app must watch the file. This
project does exactly that: the hook pushes, the plugin watches
`theme.generation`.

## Fallback

No hook (KOReader AppStore install, Flatpak without the host hook, tests):

1. Try `omarchy-theme.json` if present and its `generation` matches.
2. Otherwise read `~/.local/state/omarchy/current/theme/colors.toml`,
   resolve roles in `palette_core`, and show `colors.toml (fallback)` in the
   menu.

## Widget strategy

The plugin patches `paintTo`/render methods with `pcall` wrappers and maps only
known neutral colours. Any semantic colour is preserved. Each wrapper restores
the original field after painting, so a book cover or a coloured icon is never
recoloured.

Night mode inverts the whole framebuffer, which is incompatible with direct
palette colours. The plugin stores the user's night-mode value once in
`omarchy-theme.state` and turns it off while active; `uninstall.sh` restores
it.
