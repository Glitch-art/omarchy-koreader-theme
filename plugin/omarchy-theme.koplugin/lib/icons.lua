-- Tint monochrome KOReader icons with the palette ink/muted colour.
-- Colour icons and book images are left untouched.

local Blitbuffer = require("ffi/blitbuffer")
local ImageWidget = require("ui/widget/imagewidget")
local logger = require("logger")

local M = {}

local current = nil
local installed = false

local function colour(hex)
    return Blitbuffer.colorFromString(hex)
end

local function has_alpha(bb)
    local t = bb:getType()
    return t == Blitbuffer.TYPE_BB8A or t == Blitbuffer.TYPE_BBRGB32
end

--- Build (or reuse) an alpha mask from the icon buffer.
local function mask_for(widget)
    local src = widget._bb
    if widget._omarchy_mask and widget._omarchy_mask_src == src then
        return widget._omarchy_mask
    end
    if widget._omarchy_mask then
        widget._omarchy_mask:free()
        widget._omarchy_mask = nil
    end

    local mask = Blitbuffer.new(src.w, src.h, Blitbuffer.TYPE_BB8)
    mask:fill(Blitbuffer.Color8(0xFF))
    if widget._is_straight_alpha then
        mask:alphablitFrom(src, 0, 0, 0, 0, mask.w, mask.h)
    else
        mask:pmulalphablitFrom(src, 0, 0, 0, 0, mask.w, mask.h)
    end
    mask:invertRect(0, 0, mask.w, mask.h) -- white where the icon is opaque

    widget._omarchy_mask = mask
    widget._omarchy_mask_src = src
    return mask
end

local function install()
    if installed then return end
    installed = true

    -- Keep the alpha channel: the stock code flattens icons on white, which
    -- would produce white squares on a dark palette.
    local render = ImageWidget._render
    if render then
        function ImageWidget:_render()
            if current and self.is_icon then
                self.alpha = true
            end
            return render(self)
        end
    end

    local paint = ImageWidget.paintTo
    if not paint then return end

    function ImageWidget:paintTo(bb, x, y)
        if current and self.is_icon then
            local ok, handled = pcall(function()
                local size = self:getSize()
                if not self._bb or self.alpha ~= true or not has_alpha(self._bb) then
                    return false
                end
                local fg = self.dim and current.muted or current.ink
                local mask = mask_for(self)
                bb:colorblitFromRGB32(mask, x, y,
                    self._offset_x or 0, self._offset_y or 0,
                    size.w, size.h, colour(fg))
                if self.invert then
                    bb:invertRect(x, y, size.w, size.h)
                end
                return true
            end)
            if ok and handled then return end
            if not ok then
                logger.err("omarchy-theme: icon paint failed:", handled)
            end
        end
        return paint(self, bb, x, y)
    end
end

--- Enable tinting with palette @p, or disable it with nil.
function M.apply(p)
    if not p then return M.set_palette(nil) end
    install()
    current = p
end

function M.set_palette(p)
    current = p
end

return M
