local UIManager = require("ui/uimanager")
local logger = require("logger")
local DataStorage = require("datastorage")
local lfs = require("libs/libkoreader-lfs")

local M = {}

local INTERVAL = 2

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

--- Signature of the current theme state.
-- theme.generation changes on every `omarchy theme set`; the JSON mtime
-- catches an install-time regeneration or a manual edit.
function M.signature()
    local gen = read_file(home() .. "/.local/state/omarchy/current/theme.generation") or ""
    local json_path = DataStorage:getDataDir() .. "/omarchy-theme.json"
    local attr = lfs.attributes(json_path)
    local mtime = attr and attr.modification or 0
    return gen .. "|" .. tostring(mtime)
end

function M.check(plugin, force)
    local signature = M.signature()
    if force or signature ~= plugin._omarchy_last_signature then
        plugin._omarchy_last_signature = signature
        local ok, err = pcall(function()
            plugin:apply()
        end)
        if not ok then
            logger.err("omarchy-theme: apply failed:", err)
        end
    end
end

function M.start(plugin)
    if plugin._omarchy_running then return end
    plugin._omarchy_running = true
    plugin._omarchy_last_signature = M.signature()

    local function tick()
        if not plugin._omarchy_running then return end
        M.check(plugin, false)
        UIManager:scheduleIn(INTERVAL, tick)
    end

    UIManager:scheduleIn(INTERVAL, tick)
end

function M.stop(plugin)
    plugin._omarchy_running = false
end

return M
