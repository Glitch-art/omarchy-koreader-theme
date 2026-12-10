local UIManager = require("ui/uimanager")
local Event = require("ui/event")
local logger = require("logger")

local M = {}

local active = false

local function to_cre(hex)
    return "0x" .. hex:sub(2):upper()
end

local function css(p)
    return string.format([[
body { background-color: %s !important; color: %s !important; }
a { color: %s !important; }
]], p.paper, p.ink, p.accent)
end

function M.css(p)
    return css(p)
end

local function patch_style_tweak(plugin)
    local ui = plugin.ui
    local styletweak = ui and ui.styletweak
    if not styletweak or styletweak._omarchy_patched then return end
    local original = styletweak.getCssText
    if not original then return end

    styletweak.getCssText = function(self)
        local base = original(self)
        if not active or not plugin.palette then
            return base
        end
        local extra = css(plugin.palette)
        if base and base ~= "" then
            return base .. "\n" .. extra
        end
        return extra
    end
    styletweak._omarchy_patched = true
end

local function set_document_background(ui, cre_colour)
    local doc = ui and ui.document
    if doc and doc.setBackgroundColor and doc.provider == "crengine" then
        local ok, err = pcall(function()
            doc:setBackgroundColor(cre_colour)
            if doc.resetCallCache then
                doc:resetCallCache()
            end
        end)
        if not ok then
            logger.err("omarchy-theme: setBackgroundColor:", err)
        end
    end
end

local function refresh(ui)
    if ui then
        pcall(function()
            ui:handleEvent(Event:new("ApplyStyleSheet"))
        end)
    end
end

--- Apply page colours and reading CSS.
function M.apply(plugin, p)
    if not p then return end
    active = true

    local ok, err = pcall(function()
        G_reader_settings:saveSetting("cre_background_color", to_cre(p.paper))
        G_reader_settings:flush()
    end)
    if not ok then
        logger.err("omarchy-theme: cre_background_color:", err)
    end

    set_document_background(plugin.ui, to_cre(p.paper))
    patch_style_tweak(plugin)
    refresh(plugin.ui)

    pcall(function()
        UIManager:setDirty("all", "full")
    end)
end

--- Restore KOReader's own page colours.
function M.clear(plugin)
    active = false
    pcall(function()
        G_reader_settings:delSetting("cre_background_color")
        G_reader_settings:flush()
    end)
    set_document_background(plugin and plugin.ui, "0xFFFFFF")
    refresh(plugin and plugin.ui)
    pcall(function()
        UIManager:setDirty("all", "full")
    end)
end

return M
