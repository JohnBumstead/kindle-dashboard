-- Phone-style battery mark for e-ink. Filled shapes, no emoji.

local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")

local BatteryIcon = Widget:extend{
    level = nil,
    charging = false,
    width = 96,
    height = 32,
}

function BatteryIcon:_metrics()
    local h = self.height
    local w = self.width
    local bolt_w = math.max(10, math.floor(h * 0.50))
    local bolt_h = math.max(14, math.floor(h * 0.78))
    local nub_w = math.max(3, math.floor(h * 0.16))
    local nub_h = math.max(8, math.floor(h * 0.46))
    local body_h = math.max(12, h - 4)
    local body_w = math.max(24, w - nub_w - bolt_w - 6)
    local body_span = body_w + nub_w - 1
    local graphic_w = body_span
    if self.charging then
        graphic_w = body_span + 2 + bolt_w
    end
    return {
        bolt_w = bolt_w,
        bolt_h = bolt_h,
        nub_w = nub_w,
        nub_h = nub_h,
        body_h = body_h,
        body_w = body_w,
        body_span = body_span,
        graphic_w = graphic_w,
    }
end

function BatteryIcon:_sync_size()
    local metrics = self:_metrics()
    self.dimen = Geom:new{ w = metrics.graphic_w, h = self.height }
    return metrics
end

function BatteryIcon:init()
    self:_sync_size()
end

function BatteryIcon:getSize()
    local metrics = self:_sync_size()
    return Geom:new{ w = metrics.graphic_w, h = self.height }
end

function BatteryIcon:set_reading(reading)
    reading = reading or {}
    self.level = reading.level
    self.charging = reading.charging and true or false
    self:_sync_size()
end

local function black()
    return Blitbuffer.COLOR_BLACK
end

local function white()
    return Blitbuffer.COLOR_WHITE
end

local function rect(bb, x, y, w, h, color)
    if w > 0 and h > 0 then
        bb:paintRect(x, y, w, h, color or black())
    end
end

-- Slightly chamfered rectangle, close enough to a rounded phone-battery body.
local function roundish(bb, x, y, w, h, r, color)
    if w < 1 or h < 1 then
        return
    end
    r = math.min(r or 2, math.floor(w / 2), math.floor(h / 2))
    if r < 1 then
        rect(bb, x, y, w, h, color)
        return
    end
    rect(bb, x + r, y, w - r * 2, h, color)
    rect(bb, x, y + r, w, h - r * 2, color)
end

-- Filled lightning-bolt polygon, scanline rasterized.
local function fill_poly(bb, points, color)
    local min_y, max_y = points[1][2], points[1][2]
    for index = 2, #points do
        local py = points[index][2]
        if py < min_y then
            min_y = py
        end
        if py > max_y then
            max_y = py
        end
    end
    for y = min_y, max_y do
        local xs = {}
        local count = #points
        for index = 1, count do
            local nxt = index % count + 1
            local y1, y2 = points[index][2], points[nxt][2]
            local x1, x2 = points[index][1], points[nxt][1]
            if (y1 <= y and y2 > y) or (y2 <= y and y1 > y) then
                xs[#xs + 1] = math.floor(x1 + (y - y1) * (x2 - x1) / (y2 - y1) + 0.5)
            end
        end
        table.sort(xs)
        for index = 1, #xs - 1, 2 do
            rect(bb, xs[index], y, xs[index + 1] - xs[index] + 1, 1, color)
        end
    end
end

local function bolt(bb, ox, oy, w, h)
    -- Classic 6-point bolt, slightly thick so it stays clear at 30px.
    local function pt(fx, fy)
        return {
            ox + math.floor(w * fx + 0.5),
            oy + math.floor(h * fy + 0.5),
        }
    end
    fill_poly(bb, {
        pt(0.62, 0.00),
        pt(0.08, 0.54),
        pt(0.40, 0.54),
        pt(0.28, 1.00),
        pt(0.92, 0.40),
        pt(0.54, 0.40),
    }, black())
end

function BatteryIcon:paintTo(bb, x, y)
    local h = self.height
    local m = self:_sync_size()
    local body_h, body_w = m.body_h, m.body_w
    local bolt_w, bolt_h = m.bolt_w, m.bolt_h
    local nub_w, nub_h = m.nub_w, m.nub_h
    local body_span = m.body_span
    -- Tight width: body starts at x, label can sit just after the nub or bolt.
    local body_x = x
    local body_y = y + math.floor((h - body_h) / 2)
    local border = 2
    local radius = 3

    roundish(bb, body_x, body_y, body_w, body_h, radius, black())
    roundish(bb, body_x + border, body_y + border, body_w - border * 2, body_h - border * 2, math.max(1, radius - 1), white())

    local nub_x = body_x + body_w - 1
    local nub_y = body_y + math.floor((body_h - nub_h) / 2)
    rect(bb, nub_x, nub_y, nub_w, nub_h)

    local level = self.level
    if type(level) == "number" and level > 0 then
        if level > 8 then
            level = 8
        end
        local inset = border + 2
        local inner_x = body_x + inset
        local inner_y = body_y + inset
        local inner_w = body_w - inset * 2
        local inner_h = body_h - inset * 2
        local gap = 1
        local seg_w = math.floor((inner_w - gap * 7) / 8)
        if seg_w < 1 then
            rect(bb, inner_x, inner_y, math.floor(inner_w * level / 8), inner_h)
        else
            for index = 1, level do
                local sx = inner_x + (index - 1) * (seg_w + gap)
                rect(bb, sx, inner_y, seg_w, inner_h)
            end
        end
    end

    if self.charging then
        local bx = body_x + body_span + 2
        local by = y + math.floor((h - bolt_h) / 2)
        bolt(bb, bx, by, bolt_w, bolt_h)
    end
end

return BatteryIcon
