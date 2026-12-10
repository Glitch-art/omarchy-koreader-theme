-- Pure Lua palette utilities for the Omarchy theme plugin.
-- No KOReader dependencies: safe to test with plain luajit.

local M = {}

local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

--- Normalise a colour to lowercase "#rrggbb".
-- Accepts #rrggbb, 0xrrggbb, #aarrggbb, 0xaarrggbb and #rgb.
function M.normalize(value)
    if type(value) ~= "string" then return nil end
    local v = trim(value)
    v = v:gsub('^"(.*)"$', "%1"):gsub("^'(.*)'$", "%1")
    v = v:gsub("%s+", "")
    local hex = v:match("^#(%x%x%x%x%x%x)$")
        or v:match("^0x(%x%x%x%x%x%x)$")
        or v:match("^#%x%x(%x%x%x%x%x%x)$")
        or v:match("^0x%x%x(%x%x%x%x%x%x)$")
    if hex then return "#" .. hex:lower() end
    local r, g, b = v:match("^#(%x)(%x)(%x)$")
    if r then return "#" .. r .. r .. g .. g .. b .. b end
    return nil
end

local function strip_comment(line)
    local out, quote = {}, nil
    for i = 1, #line do
        local c = line:sub(i, i)
        if quote then
            if c == quote then quote = nil end
            out[#out + 1] = c
        elseif c == '"' or c == "'" then
            quote = c
            out[#out + 1] = c
        elseif c == "#" then
            break
        else
            out[#out + 1] = c
        end
    end
    return table.concat(out)
end

local function toml_value(raw)
    raw = trim(raw)
    raw = raw:gsub('^"(.*)"$', "%1"):gsub("^'(.*)'$", "%1")
    return raw
end

--- Minimal TOML reader for the keys used by Omarchy themes.
function M.parse_string(text)
    local values = {}
    for raw_line in (text .. "\n"):gmatch("(.-)\n") do
        local line = strip_comment(raw_line)
        local key, raw = line:match("^%s*([%w_%-]+)%s*=%s*(.-)%s*$")
        if key and raw and raw ~= "" then
            values[key] = toml_value(raw)
        end
    end
    return values
end

function M.parse_file(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local text = f:read("*all")
    f:close()
    if not text then return nil end
    return M.parse_string(text)
end

local function rgb(hex)
    hex = M.normalize(hex)
    if not hex then return nil end
    return tonumber(hex:sub(2, 3), 16),
        tonumber(hex:sub(4, 5), 16),
        tonumber(hex:sub(6, 7), 16)
end

--- Linear mix of two colours; pct may be 0..100 or 0..1.
function M.mix(a, b, pct)
    a, b = M.normalize(a), M.normalize(b)
    if not a or not b then return a or b end
    local p = tonumber(pct) or 0
    if p <= 1 then p = p * 100 end
    if p < 0 then p = 0 elseif p > 100 then p = 100 end
    local ar, ag, ab = rgb(a)
    local br, bg, bb = rgb(b)
    local function channel(x, y)
        return math.floor((x * (100 - p) + y * p + 50) / 100)
    end
    return string.format("#%02x%02x%02x", channel(ar, br), channel(ag, bg), channel(ab, bb))
end

function M.luminance(hex)
    local r, g, b = rgb(hex)
    if not r then return 0 end
    return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255
end

function M.contrast(a, b)
    local la, lb = M.luminance(a), M.luminance(b)
    if la < lb then la, lb = lb, la end
    return (la + 0.05) / (lb + 0.05)
end

local function first(raw, keys)
    for _, key in ipairs(keys) do
        local v = M.normalize(raw[key])
        if v then return v end
    end
    return nil
end

--- Resolve semantic roles from raw colors.toml keys.
function M.roles(raw)
    raw = raw or {}
    local paper = first(raw, { "background", "color0" }) or "#ffffff"
    local ink = first(raw, { "foreground", "color7", "color15" }) or "#000000"
    local accent = first(raw, { "accent", "blue", "color4" }) or "#3264eb"
    local selection = first(raw, { "selection", "selection_background" })
        or M.mix(paper, ink, 15)
    local selection_foreground = first(raw, { "selection_foreground" }) or ink
    local muted = first(raw, { "muted", "dark_foreground", "color8" })
        or M.mix(paper, ink, 45)
    local mode = raw.mode or raw.theme_type
    if mode ~= "light" and mode ~= "dark" then
        mode = M.luminance(paper) > 0.5 and "light" or "dark"
    end
    return {
        paper = paper,
        ink = ink,
        muted = muted,
        accent = accent,
        selection = selection,
        selection_foreground = selection_foreground,
        mode = mode,
        dark_background = first(raw, { "dark_background" }),
        lighter_background = first(raw, { "lighter_background" }),
        darker_background = first(raw, { "darker_background" }),
    }
end

--- Fill missing roles and derive panel/border colours.
function M.derive(p)
    p = p or {}
    p.paper = M.normalize(p.paper) or "#ffffff"
    p.ink = M.normalize(p.ink) or "#000000"
    p.muted = M.normalize(p.muted) or M.mix(p.paper, p.ink, 45)
    p.accent = M.normalize(p.accent) or "#3264eb"
    p.selection = M.normalize(p.selection) or M.mix(p.paper, p.ink, 15)
    p.selection_foreground = M.normalize(p.selection_foreground) or p.ink
    p.dark_background = M.normalize(p.dark_background)
    p.lighter_background = M.normalize(p.lighter_background)
    p.darker_background = M.normalize(p.darker_background)
    p.panel = p.dark_background or M.mix(p.paper, p.ink, 6)
    p.panel_alt = p.lighter_background or M.mix(p.paper, p.ink, 10)
    p.border = p.muted or M.mix(p.paper, p.ink, 20)
    if p.mode ~= "light" and p.mode ~= "dark" then
        p.mode = M.luminance(p.paper) > 0.5 and "light" or "dark"
    end
    return p
end

function M.from_table(t)
    return M.derive(t)
end

return M
