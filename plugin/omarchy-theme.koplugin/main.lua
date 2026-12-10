--[[--
Omarchy theme for KOReader.

Follows the active Omarchy theme by consuming the JSON written by this
project's `theme-set.d/50-koreader.sh` hook, with a direct `colors.toml`
read as fallback when the hook is not installed.

@module koplugin.omarchy_theme
--]]--

local WidgetContainer = require("ui/widget/container/widgetcontainer")
local UIManager = require("ui/uimanager")
local Event = require("ui/event")
local DataStorage = require("datastorage")
local logger = require("logger")
local _ = require("gettext")

local Palette = require("lib/palette")
local Page = require("lib/page")
local UI = require("lib/ui")
local Icons = require("lib/icons")
local Watcher = require("lib/watcher")
local Menu = require("lib/menu")

local STATE_FILE = "omarchy-theme.state"

-- Neutral palette used when the user disables the integration.
local NEUTRAL = {
    name = "koreader",
    mode = "light",
    paper = "#ffffff",
    ink = "#000000",
    muted = "#888888",
    accent = "#0066ff",
    selection = "#cccccc",
    selection_foreground = "#000000",
    panel = "#eeeeee",
    panel_alt = "#f5f5f5",
    border = "#cccccc",
}

local Omarchy = WidgetContainer:extend{
    name = "omarchy_theme",
}

function Omarchy:init()
    self.palette, self.source = Palette.load()

    if self.ui and self.ui.menu then
        self.ui.menu:registerToMainMenu(self)
    end

    if self:isEnabled() then
        self:apply(true)
        Watcher.start(self)
    end
end

function Omarchy:isEnabled()
    return G_reader_settings:readSetting("omarchy_theme_enabled", true) ~= false
end

function Omarchy:option(key)
    return G_reader_settings:readSetting(key, true) ~= false
end

function Omarchy:setOption(key, value)
    G_reader_settings:saveSetting(key, value and true or false)
    G_reader_settings:flush()
    self:apply(true)
end

function Omarchy:setEnabled(enabled)
    G_reader_settings:saveSetting("omarchy_theme_enabled", enabled and true or false)
    G_reader_settings:flush()
    if enabled then
        self:apply(true)
        Watcher.start(self)
    else
        Watcher.stop(self)
        self:restoreLook()
    end
end

--- Remember the user's night mode once, then turn it off.
-- Direct palette colours and KOReader night mode (which inverts the whole
-- framebuffer) cannot coexist.
function Omarchy:disableNightMode()
    if not G_reader_settings:has("omarchy_theme_prev_night_mode") then
        G_reader_settings:saveSetting("omarchy_theme_prev_night_mode",
            G_reader_settings:isTrue("night_mode"))
        G_reader_settings:flush()
        self:writeState()
    end
    if G_reader_settings:isTrue("night_mode") then
        pcall(function()
            UIManager:broadcastEvent(Event:new("SetNightMode", false))
        end)
    end
end

function Omarchy:writeState()
    local f = io.open(DataStorage:getDataDir() .. "/" .. STATE_FILE, "w")
    if not f then return end
    f:write("prev_night_mode=", tostring(G_reader_settings:isTrue("omarchy_theme_prev_night_mode")), "\n")
    f:write("source=", tostring(self.source), "\n")
    f:close()
end

--- Apply the palette to page and interface.
-- @param force ignore the enabled flag (used after a settings change)
function Omarchy:apply(force)
    if not force and not self:isEnabled() then return end
    if not self:isEnabled() then return end

    self.palette, self.source = Palette.load()
    if not self.palette then
        logger.warn("omarchy-theme: no palette available")
        return
    end
    self:writeState()

    self:disableNightMode()

    if self:option("omarchy_theme_page") then
        Page.apply(self, self.palette)
    else
        Page.clear(self)
    end

    if self:option("omarchy_theme_ui") then
        UI.apply(self, self.palette)
    else
        UI.clear(self)
    end

    if self:option("omarchy_theme_icons") then
        Icons.apply(self.palette)
    else
        Icons.set_palette(nil)
    end

    pcall(function()
        UIManager:setDirty("all", "full")
    end)
end

--- Undo every visual change without touching the hook or settings.
function Omarchy:restoreLook()
    Page.apply(self, NEUTRAL)
    UI.clear(self)
    Icons.set_palette(nil)
    pcall(function()
        UIManager:setDirty("all", "full")
    end)
end

function Omarchy:addToMainMenu(menu_items)
    menu_items.omarchy_theme = {
        text = _("Omarchy theme"),
        sorting_hint = "setting",
        sub_item_table = Menu.build(self),
    }
end

function Omarchy:onResume()
    if self:isEnabled() then
        Watcher.check(self, true)
    end
end

return Omarchy
