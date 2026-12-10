local Blitbuffer = require("ffi/blitbuffer")
local logger = require("logger")

local FrameContainer = require("ui/widget/container/framecontainer")
local TextWidget = require("ui/widget/textwidget")
local TextBoxWidget = require("ui/widget/textboxwidget")
local ProgressWidget = require("ui/widget/progresswidget")

local M = {}

local current = nil
local installed = false

local function colour(hex)
    return Blitbuffer.colorFromString(hex)
end

local function rgb_of(c)
    if not c then return nil end
    local ok, r, g, b = pcall(function()
        if Blitbuffer.isColor8(c) then
            local v = c.a
            return v, v, v
        end
        if c.r ~= nil then
            return c.r, c.g, c.b
        end
        return nil
    end)
    if not ok or r == nil then return nil end
    return r, g, b
end

local function is_gray(r, g, b)
    return r == g and g == b
end

local function map_bg(c)
    if not current then return c end
    if not c then return c end
    local r, g, b = rgb_of(c)
    if not r or not is_gray(r, g, b) then return c end
    if r >= 245 then return colour(current.paper) end
    if r <= 10 then return colour(current.ink) end
    if r >= 200 then return colour(current.panel_alt) end
    if r >= 90 then return colour(current.panel) end
    return colour(current.border)
end

local function map_border(c)
    if not current then return c end
    if not c then return c end
    local r, g, b = rgb_of(c)
    if not r or not is_gray(r, g, b) then return c end
    if r >= 245 then return colour(current.paper) end
    return colour(current.border)
end

local function map_fg(c)
    if not current then return c end
    if not c then return c end
    local r, g, b = rgb_of(c)
    if not r or not is_gray(r, g, b) then return c end
    if r <= 10 then return colour(current.ink) end
    if r >= 245 then return colour(current.paper) end
    return colour(current.muted)
end

local function map_fill(c)
    if not current then return c end
    if not c then return c end
    local r, g, b = rgb_of(c)
    if not r or not is_gray(r, g, b) then return c end
    return colour(current.accent)
end

local function install()
    if installed then return end
    installed = true

    local frame_paint = FrameContainer.paintTo
    if frame_paint then
        function FrameContainer:paintTo(bb, x, y)
            local bg, border = self.background, self.color
            self.background = map_bg(bg)
            self.color = map_border(border)
            local ok, err = pcall(frame_paint, self, bb, x, y)
            self.background, self.color = bg, border
            if not ok then logger.err("omarchy-theme: FrameContainer:", err) end
        end
    end

    local text_paint = TextWidget.paintTo
    if text_paint then
        function TextWidget:paintTo(bb, x, y)
            local fg = self.fgcolor
            self.fgcolor = map_fg(fg)
            local ok, err = pcall(text_paint, self, bb, x, y)
            self.fgcolor = fg
            if not ok then logger.err("omarchy-theme: TextWidget:", err) end
        end
    end

    local textbox_render = TextBoxWidget._renderText
    if textbox_render then
        function TextBoxWidget:_renderText(...)
            local fg, bg = self.fgcolor, self.bgcolor
            self.fgcolor = map_fg(fg)
            self.bgcolor = map_bg(bg)
            local ok, a, b = pcall(textbox_render, self, ...)
            self.fgcolor, self.bgcolor = fg, bg
            if not ok then
                logger.err("omarchy-theme: TextBoxWidget:", a)
                return
            end
            return a, b
        end
    end

    local progress_paint = ProgressWidget.paintTo
    if progress_paint then
        function ProgressWidget:paintTo(bb, x, y)
            local bg, border = self.bgcolor, self.bordercolor
            local fill, alt = self.fillcolor, self.altcolor
            self.bgcolor = map_bg(bg)
            self.bordercolor = map_border(border)
            self.fillcolor = map_fill(fill)
            self.altcolor = map_bg(alt)
            local ok, err = pcall(progress_paint, self, bb, x, y)
            self.bgcolor, self.bordercolor = bg, border
            self.fillcolor, self.altcolor = fill, alt
            if not ok then logger.err("omarchy-theme: ProgressWidget:", err) end
        end
    end
end

--- Set the palette used by the widget patches.
function M.set_palette(p)
    current = p
end

--- Apply ReaderView surfaces (page, outer page, page gap).
function M.apply_reader(ui, p)
    if not ui or not p then return end
    local view = ui.view
    if view then
        view.page_bgcolor = colour(p.paper)
        view.outer_page_color = colour(p.panel)
        if view.page_gap then
            view.page_gap.color = colour(p.panel)
        end
    end
end

function M.apply(plugin, p)
    if not p then return end
    install()
    M.set_palette(p)
    M.apply_reader(plugin.ui, p)
end

--- Stop mapping widgets and restore the default reader surfaces.
function M.clear(plugin)
    M.set_palette(nil)
    local view = plugin and plugin.ui and plugin.ui.view
    if view then
        view.page_bgcolor = Blitbuffer.COLOR_WHITE
        view.outer_page_color = Blitbuffer.gray(8 / 15)
        if view.page_gap then
            view.page_gap.color = Blitbuffer.gray(8 / 15)
        end
    end
end

return M
