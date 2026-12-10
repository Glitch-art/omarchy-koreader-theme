local DataStorage = require("datastorage")
local json = require("json")
local logger = require("logger")
local Core = require("lib/palette_core")

local M = {}

local MAX_JSON_BYTES = 64 * 1024

local function home()
    return os.getenv("HOME") or ""
end

local function read_file(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local text = f:read("*all")
    f:close()
    return text
end

--- Coerce a decoded JSON field to a short string.
local function safe_string(value, default, max_len)
    if type(value) ~= "string" or value == "" then
        return default
    end
    return value:sub(1, max_len or 64)
end

local function generation()
    return read_file(home() .. "/.local/state/omarchy/current/theme.generation")
end

local function colors_paths()
    return {
        home() .. "/.local/state/omarchy/current/theme/colors.toml",
        home() .. "/.config/omarchy/current/theme/colors.toml",
    }
end

--- Load the palette.
-- Prefers the JSON written by theme-set.d/50-koreader.sh; falls back to
-- reading colors.toml directly when the hook is missing or stale.
-- @return palette table, source ("hook" | "colors.toml" | "none")
function M.load()
    local json_path = DataStorage:getDataDir() .. "/omarchy-theme.json"
    local content = read_file(json_path)
    if content and #content <= MAX_JSON_BYTES then
        local ok, decoded = pcall(json.decode, content)
        if ok and type(decoded) == "table" then
            local gen = generation()
            local fresh = not gen or not decoded.generation or decoded.generation == gen
            if fresh then
                local palette = Core.from_table(decoded)
                if palette and palette.paper and palette.ink then
                    palette.name = safe_string(decoded.name, "omarchy", 64)
                    palette.mode = safe_string(decoded.mode, palette.mode, 8)
                    return palette, "hook"
                end
            else
                logger.warn("omarchy-theme: JSON is stale, falling back to colors.toml")
            end
        else
            logger.warn("omarchy-theme: invalid omarchy-theme.json")
        end
    elseif content then
        logger.warn("omarchy-theme: omarchy-theme.json too large, ignoring")
    end

    for _, path in ipairs(colors_paths()) do
        local raw = Core.parse_file(path)
        if raw then
            return Core.derive(Core.roles(raw)), "colors.toml"
        end
    end

    return nil, "none"
end

function M.generation()
    return generation()
end

return M
