local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local _ = require("gettext")

local M = {}

local function origin_label(plugin)
    if plugin.source == "hook" then return _("hook") end
    if plugin.source == "colors.toml" then return _("colors.toml (fallback)") end
    return _("none")
end

local function status_text(plugin)
    local p = plugin.palette
    if not p then
        return _("no palette found")
    end
    return string.format("%s · %s · %s",
        p.name or "?", p.mode or "?", origin_label(plugin))
end

function M.build(plugin)
    return {
        {
            text_func = function()
                return _("Status: %1"):format(status_text(plugin))
            end,
            enabled = false,
            keep_menu_open = true,
        },
        {
            text = _("Enabled"),
            checked_func = function() return plugin:isEnabled() end,
            callback = function() plugin:setEnabled(not plugin:isEnabled()) end,
        },
        {
            text = _("Theme the book page"),
            checked_func = function() return plugin:option("omarchy_theme_page") end,
            callback = function()
                plugin:setOption("omarchy_theme_page", not plugin:option("omarchy_theme_page"))
            end,
        },
        {
            text = _("Theme the interface"),
            checked_func = function() return plugin:option("omarchy_theme_ui") end,
            callback = function()
                plugin:setOption("omarchy_theme_ui", not plugin:option("omarchy_theme_ui"))
            end,
        },
        {
            text = _("Tint monochrome icons"),
            checked_func = function() return plugin:option("omarchy_theme_icons") end,
            callback = function()
                plugin:setOption("omarchy_theme_icons", not plugin:option("omarchy_theme_icons"))
            end,
        },
        {
            text = _("Reapply now"),
            keep_menu_open = true,
            callback = function()
                plugin:apply(true)
                UIManager:show(InfoMessage:new{
                    text = _("Omarchy palette reapplied."),
                    timeout = 2,
                })
            end,
        },
        {
            text = _("About"),
            keep_menu_open = true,
            callback = function()
                UIManager:show(InfoMessage:new{
                    text = _([[
Omarchy theme for KOReader

Reads the active Omarchy palette from the hook at:
~/.config/omarchy/hooks/theme-set.d/50-koreader.sh

Fallback: reads ~/.local/state/omarchy/current/theme/colors.toml directly.

If the status says "colors.toml (fallback)", run install.sh again to
(re)install the hook.]]),
                })
            end,
        },
    }
end

return M
