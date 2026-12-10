#!/usr/bin/env luajit
-- Pure Lua tests for lib/palette_core.lua. Run: luajit tests/palette_spec.lua

local here = (arg and arg[0] or "tests/palette_spec.lua"):match("^(.*)/[^/]*$") or "."
package.path = here .. "/../plugin/omarchy-theme.koplugin/?.lua;" .. package.path

local Core = require("lib/palette_core")

local passed, failed = 0, 0

local function check(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed = passed + 1
        io.write("ok   ", name, "\n")
    else
        failed = failed + 1
        io.write("FAIL ", name, "\n     ", tostring(err), "\n")
    end
end

local function eq(a, b, label)
    if a ~= b then
        error(string.format("%s: expected %s, got %s", label or "value", tostring(b), tostring(a)), 2)
    end
end

check("normalize #RRGGBB", function()
    eq(Core.normalize("#AABBCC"), "#aabbcc")
end)

check("normalize 0xRRGGBB", function()
    eq(Core.normalize("0xAABBCC"), "#aabbcc")
end)

check("normalize #AARRGGBB drops alpha", function()
    eq(Core.normalize("#80AABBCC"), "#aabbcc")
end)

check("normalize quoted value", function()
    eq(Core.normalize('"#Fafafa"'), "#fafafa")
end)

check("normalize rejects junk", function()
    eq(Core.normalize("not-a-colour"), nil)
    eq(Core.normalize(nil), nil)
end)

check("mix 0%", function()
    eq(Core.mix("#000000", "#ffffff", 0), "#000000")
end)

check("mix 100%", function()
    eq(Core.mix("#000000", "#ffffff", 100), "#ffffff")
end)

check("mix 50%", function()
    eq(Core.mix("#000000", "#ffffff", 50), "#808080")
end)

check("mix accepts 0..1", function()
    eq(Core.mix("#000000", "#ffffff", 0.5), "#808080")
end)

check("luminance white and black", function()
    local white = Core.luminance("#ffffff")
    local black = Core.luminance("#000000")
    if math.abs(white - 1) > 1e-9 then error("white luminance " .. white) end
    eq(black, 0)
end)

check("contrast white/black", function()
    local c = Core.contrast("#ffffff", "#000000")
    if c < 20 or c > 22 then
        error("unexpected contrast " .. c)
    end
end)

check("parse lupine fixture", function()
    local raw = Core.parse_file(here .. "/fixtures/lupine.toml")
    if not raw then error("fixture not readable") end
    local p = Core.derive(Core.roles(raw))
    eq(p.paper, "#fafafa", "paper")
    eq(p.ink, "#212121", "ink")
    eq(p.muted, "#9e9e9e", "muted")
    eq(p.accent, "#3264eb", "accent")
    eq(p.mode, "light", "mode")
    eq(p.panel, "#ececec", "panel")
    eq(p.panel_alt, "#f5f5f5", "panel_alt")
end)

check("parse tokyo-night fixture", function()
    local raw = Core.parse_file(here .. "/fixtures/tokyo-night.toml")
    if not raw then error("fixture not readable") end
    local p = Core.derive(Core.roles(raw))
    eq(p.paper, "#1a1b26", "paper")
    eq(p.ink, "#a9b1d6", "ink")
    eq(p.muted, "#414868", "muted")
    eq(p.accent, "#7aa2f7", "accent")
    eq(p.mode, "dark", "mode")
end)

check("empty theme falls back", function()
    local p = Core.derive(Core.roles({}))
    eq(p.paper, "#ffffff", "paper")
    eq(p.ink, "#000000", "ink")
    eq(p.mode, "light", "mode")
    eq(p.accent, "#3264eb", "accent")
    eq(p.selection, "#d9d9d9", "selection")
    eq(p.muted, "#8c8c8c", "muted")
end)

check("mode inferred from background", function()
    local p = Core.derive(Core.roles({ background = "#101010" }))
    eq(p.mode, "dark")
end)

check("malformed TOML does not crash", function()
    local raw = Core.parse_string("this is not toml\nbackground = \n= bad\n")
    local p = Core.derive(Core.roles(raw))
    eq(p.paper, "#ffffff")
end)

check("comments are stripped", function()
    local raw = Core.parse_string('background = "#123456" # a comment\n')
    eq(raw.background, "#123456")
end)

check("derive fills panel and border", function()
    local p = Core.derive({ paper = "#ffffff", ink = "#000000", mode = "light" })
    if not p.panel or not p.border then
        error("panel/border not derived")
    end
end)

check("roles ignore non-string colour values", function()
    local p = Core.derive(Core.roles({
        background = 123,
        foreground = {},
        accent = true,
        mode = {},
    }))
    eq(p.paper, "#ffffff", "paper")
    eq(p.ink, "#000000", "ink")
    eq(p.accent, "#3264eb", "accent")
    eq(p.mode, "light", "mode")
end)

io.write(string.format("\n%d passed, %d failed\n", passed, failed))
os.exit(failed == 0 and 0 or 1)
