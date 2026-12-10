# omarchy-koreader-theme

Make [KOReader](https://github.com/koreader/koreader) follow the active
[Omarchy](https://omarchy.org) theme: book page, interface colours and
monochrome icons.

No third‑party theme plugin is used. This project ships its own KOReader
plugin plus a native Omarchy `theme-set.d` hook, so the palette is pushed to
KOReader on every `omarchy theme set`.

## Demo

KOReader follows the active Omarchy theme while it is open. In this 50-second
recording the desktop moves through a light theme and several dark ones: book
page, footer, file manager and monochrome icons all repaint in about a second,
with no KOReader restart:

![KOReader following several Omarchy themes](assets/demo-live-theme-switch.gif)

| Flexoki Light | Tokyo Night |
| --- | --- |
| ![Flexoki Light home screen](assets/screenshot-flexoki-light-home.png) | ![Tokyo Night home screen](assets/screenshot-tokyo-night-home.png) |

## How it works

```
omarchy theme set <name>
        │
        ├─ ~/.local/state/omarchy/current/theme/colors.toml   (source of truth)
        │
        └─ theme-set.d/50-koreader.sh          (this repo, installed by install.sh)
                │
                └─ ~/.config/koreader/omarchy-theme.json      (generated, atomic)
                        │
                        └─ omarchy-theme.koplugin (KOReader)
                              · watches theme.generation every 2 s
                              · themes page, UI and icons
```

* The **hook** translates `colors.toml` (resolving aliases with
  `omarchy-theme-color`) into a small JSON document.
* The **plugin** reads that JSON with KOReader's bundled LuaJSON, watches
  `theme.generation`, and repaints without restarting.
* If the hook is missing (for example when installing the plugin from the
  KOReader AppStore), the plugin reads `colors.toml` directly. The menu shows
  which source is in use.

The generated file is data, not code, and is written with `mktemp` + `mv`
so a reader running in parallel never sees a half‑written palette.

## Requirements

* Omarchy (for the hook) — works without it using the fallback.
* KOReader 2026.07 or newer.
* `jq` for the hook. The plugin itself has no extra dependencies.

## Install

```bash
git clone https://github.com/Glitch-art/omarchy-koreader-theme
cd omarchy-koreader-theme
./install.sh
```

`install.sh` is idempotent and does not need `sudo`:

1. copies `plugin/omarchy-theme.koplugin/` to
   `~/.config/koreader/plugins/` (or your Flatpak data dir);
2. installs `theme-set.d/50-koreader.sh` to
   `~/.config/omarchy/hooks/theme-set.d/`;
3. runs the hook once so the palette exists immediately.

Restart KOReader, open a book, and the page should already match the theme.
Switch theme with `omarchy theme set tokyo-night` while KOReader is open: the
page and interface repaint within a couple of seconds.

## Settings

KOReader → menu → **Omarchy theme**:

* **Status** — theme name, light/dark, palette origin (`hook` or fallback).
* **Enabled** — turn the whole integration on/off.
* **Theme the book page** — page background, text and link colours.
* **Theme the interface** — menus, dialogs, footer, progress bars.
* **Tint monochrome icons** — recolour icons so they stay visible on dark
  backgrounds.
* **Reapply now** — force a reload.

Because direct colours and KOReader's *night mode* (which inverts the whole
framebuffer) cannot coexist, the plugin records your night‑mode setting once
and switches it off while it is active.

## Uninstall

```bash
./uninstall.sh
```

It removes the plugin, the hook, the generated palette and the plugin state,
and restores `night_mode` (and removes `cre_background_color`) in
`settings.reader.lua`. A timestamped backup of the settings file is written
first. Use `./uninstall.sh --keep-settings` to remove the files but keep the
KOReader settings.

## Distribution

* GitHub releases ship `omarchy-theme.koplugin.zip` for the KOReader AppStore
  and manual installs. That path uses the `colors.toml` fallback unless the
  user also installs the hook.
* AUR packaging may ship the hook and the plugin payload under
  `/usr/share/omarchy-koreader-theme/`; it never writes to `$HOME` from
  `pacman`.

`plugins.omarchy.org` only accepts QML plugins for `omarchy-shell`; a Lua
KOReader plugin is not eligible.

## Limitations

* EPUB (crengine) is fully themed. PDF, DJVU and CBZ keep their own page
  rendering; only the surrounding UI is themed.
* Lone colour icons and cover images are left untouched.
* Very aggressive book CSS can override the page background; the injected
  rules use `!important` but are still CSS.
* `appearance.koplugin` also rewrites widget colours. Do not enable both at
  the same time.

## Privacy and security

* **No network access.** Neither the plugin nor the hook makes requests, and
  there is no telemetry or analytics.
* **Minimal reads.** The plugin reads only Omarchy's theme state
  (`theme.name`, `theme.generation`, `colors.toml`) and its own file in the
  KOReader data dir. It does not read books, dictionaries, history or
  settings beyond the keys it owns.
* **Data, not code.** `omarchy-theme.json` is decoded with LuaJSON, never
  executed. Themes cannot inject Lua.
* **Bounded input.** The generated file is ignored above 64 KiB, every field
  is type-checked, and only validated `#rrggbb` colours are applied.
* **Safe writes.** The hook writes with `mktemp` + `mv` (atomic) and the
  resulting file is user-only (`0600`).
* **User-level only.** `install.sh`/`uninstall.sh` never use `sudo`, refuse
  unsafe target paths, and back up `settings.reader.lua` before editing it.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
