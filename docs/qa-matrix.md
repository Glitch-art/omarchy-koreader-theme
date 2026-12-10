# QA matrix

Run each row at least once before a release, with the palette source shown.
Record the result and keep the screenshot.

## Environment

| Item | Value |
| --- | --- |
| KOReader | 2026.07 (`/opt/appimages/koreader.AppImage`) |
| Sample book | `Anne-Laure Le Cunff - Tiny Experiments.epub` |
| Light theme | `lupine` |
| Dark theme | `tokyo-night` |

## Checks

| Area | Light | Dark |
| --- | --- | --- |
| Book page background | `#fafafa` ±2 | `#1a1b26` ±2 |
| Book text | `#212121` ±2 | `#a9b1d6` ±2 |
| Links | accent visible | accent visible |
| Page surround / gap | panel tone | panel tone |
| Top/bottom menus | readable, no white slabs | readable, no black slabs |
| File manager list rows | paper background, ink text | paper background, ink text |
| TOC / bookmarks dialog | readable | readable |
| Dictionary popup | readable | readable |
| Footnote popup | readable | readable |
| Keyboard | readable, cursor visible | readable, cursor visible |
| Footer text + progress | readable, accent bar | readable, accent bar |
| Icons | no white squares | visible, tinted |
| Cover images | untouched | untouched |

## Behaviour

- [ ] `omarchy theme set tokyo-night` with KOReader open repaints in ≤ 3 s.
- [ ] Removing `50-koreader.sh` keeps working via `colors.toml`; menu says
      `colors.toml (fallback)`.
- [ ] An invalid `omarchy-theme.json` is ignored (no crash, fallback used).
- [ ] `omarchy theme set` twice in a row leaves one valid JSON.
- [ ] Disable → enable in the menu restores the same look.
- [ ] `uninstall.sh` restores `night_mode` and removes `cre_background_color`.
- [ ] `debug.log` has no `omarchy-theme:` errors.

## Pixel sampling

```bash
grim -g "$(slurp)" /tmp/koreader-light.png
magick /tmp/koreader-light.png -format '%[pixel:p{400,400}]' info:
```
