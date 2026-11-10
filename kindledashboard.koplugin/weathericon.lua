-- Bold monochrome weather marks for e-ink. Filled shapes, no emoji.

local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")

local WeatherIcon = Widget:extend{
    kind = "unknown",
    size = 96,
}

function WeatherIcon:init()
    self.dimen = Geom:new{ w = self.size, h = self.size }
end

local function black()
    return Blitbuffer.COLOR_BLACK
end

local function white()
    return Blitbuffer.COLOR_WHITE
end

local function disk(bb, cx, cy, r, color)
    if r > 1 then
        bb:paintCircle(cx, cy, r, color or black(), r)
    end
end

local function thick_ray(bb, cx, cy, inner, outer, angle, thick)
    local dx = math.cos(angle)
    local dy = math.sin(angle)
    local span = math.max(outer - inner, 1)
    for step = 0, span do
        local dist = inner + step
        local px = cx + math.floor(dx * dist + 0.5)
        local py = cy + math.floor(dy * dist + 0.5)
        bb:paintRect(px - thick, py - thick, thick * 2 + 1, thick * 2 + 1, black())
    end
end

local function sun(bb, cx, cy, radius, ray_length, thick)
    for index = 0, 7 do
        thick_ray(bb, cx, cy, radius + 3, radius + ray_length, index * math.pi / 4, thick)
    end
    disk(bb, cx, cy, radius)
end

local function moon(bb, cx, cy, radius)
    disk(bb, cx, cy, radius)
    disk(bb, cx + math.floor(radius * 0.42), cy - math.floor(radius * 0.12), math.floor(radius * 0.82), white())
end

-- Classic three-lobe cloud with a flat base. Filled, so it stays a silhouette.
local function cloud(bb, x, y, w, h)
    local base_top = y + math.floor(h * 0.52)
    local base_h = math.floor(h * 0.40)
    bb:paintRect(x + math.floor(w * 0.16), base_top, math.floor(w * 0.70), base_h, black())
    disk(bb, x + math.floor(w * 0.30), y + math.floor(h * 0.58), math.floor(h * 0.36))
    disk(bb, x + math.floor(w * 0.52), y + math.floor(h * 0.40), math.floor(h * 0.44))
    disk(bb, x + math.floor(w * 0.74), y + math.floor(h * 0.56), math.floor(h * 0.32))
end

local function rain_line(bb, x, y, length, thick)
    for step = 0, length do
        bb:paintRect(x + math.floor(step * 0.35), y + step, thick, thick, black())
    end
end

local function flake(bb, cx, cy, arm, thick)
    thick = math.max(2, thick)
    bb:paintRect(cx - thick, cy - arm, thick * 2 + 1, arm * 2 + 1, black())
    bb:paintRect(cx - arm, cy - thick, arm * 2 + 1, thick * 2 + 1, black())
    local slash = math.max(1, thick - 1)
    for step = -arm, arm, 2 do
        local dx = math.floor(step * 0.72)
        bb:paintRect(cx + dx - slash, cy + dx - slash, slash * 2 + 1, slash * 2 + 1, black())
        bb:paintRect(cx + dx - slash, cy - dx - slash, slash * 2 + 1, slash * 2 + 1, black())
    end
end

local function bolt(bb, ox, oy, s)
    local thick = math.max(5, math.floor(s * 0.07))
    local upper = math.floor(s * 0.28)
    for step = 0, upper do
        bb:paintRect(ox + step, oy + step, thick, thick, black())
    end
    local mid_y = oy + upper
    bb:paintRect(ox - math.floor(s * 0.16), mid_y, math.floor(s * 0.50), thick, black())
    local lower_x = ox - math.floor(s * 0.10)
    for step = 0, math.floor(s * 0.36) do
        bb:paintRect(lower_x + step, mid_y + step, thick, thick, black())
    end
end

function WeatherIcon:paintTo(bb, x, y)
    local s = self.size
    local kind = self.kind or "unknown"
    local function px(fraction)
        return math.floor(s * fraction)
    end
    if kind == "clear" then
        sun(bb, x + px(0.50), y + px(0.50), px(0.16), px(0.22), math.max(2, px(0.035)))
    elseif kind == "moon" then
        moon(bb, x + px(0.46), y + px(0.50), px(0.28))
    elseif kind == "partly" then
        sun(bb, x + px(0.34), y + px(0.32), px(0.11), px(0.14), math.max(2, px(0.03)))
        cloud(bb, x + px(0.16), y + px(0.36), px(0.76), px(0.52))
    elseif kind == "cloudy" then
        cloud(bb, x + px(0.08), y + px(0.18), px(0.84), px(0.62))
    elseif kind == "fog" then
        local thick = math.max(4, px(0.07))
        for index = 0, 3 do
            local inset = (index % 2) * px(0.10)
            bb:paintRect(x + px(0.12) + inset, y + px(0.18) + index * px(0.18), px(0.74) - inset, thick, black())
        end
    elseif kind == "wind" then
        local thick = math.max(4, px(0.07))
        bb:paintRect(x + px(0.12), y + px(0.28), px(0.70), thick, black())
        bb:paintRect(x + px(0.74), y + px(0.18), thick, px(0.12), black())
        bb:paintRect(x + px(0.22), y + px(0.48), px(0.62), thick, black())
        bb:paintRect(x + px(0.16), y + px(0.48), thick, px(0.12), black())
        bb:paintRect(x + px(0.18), y + px(0.68), px(0.50), thick, black())
        bb:paintRect(x + px(0.62), y + px(0.68), thick, px(0.12), black())
    elseif kind == "rain" or kind == "showers" or kind == "mix" then
        if kind == "showers" then
            sun(bb, x + px(0.30), y + px(0.24), px(0.09), px(0.10), math.max(2, px(0.025)))
        end
        cloud(bb, x + px(0.08), y + px(0.02), px(0.84), px(0.46))
        local thick = math.max(4, px(0.055))
        local length = px(kind == "showers" and 0.14 or 0.18)
        local top = y + px(0.58)
        rain_line(bb, x + px(0.26), top, length, thick)
        rain_line(bb, x + px(0.46), top + px(0.04), length, thick)
        rain_line(bb, x + px(0.66), top, length, thick)
        if kind == "mix" then
            flake(bb, x + px(0.36), y + px(0.84), px(0.10), math.max(2, px(0.03)))
            flake(bb, x + px(0.66), y + px(0.82), px(0.10), math.max(2, px(0.03)))
        end
    elseif kind == "snow" then
        cloud(bb, x + px(0.10), y + px(0.00), px(0.80), px(0.36))
        flake(bb, x + px(0.32), y + px(0.68), px(0.16), 2)
        flake(bb, x + px(0.68), y + px(0.72), px(0.16), 2)
    elseif kind == "storm" then
        cloud(bb, x + px(0.06), y + px(0.00), px(0.88), px(0.44))
        bolt(bb, x + px(0.42), y + px(0.48), s)
    else
        local thick = math.max(4, px(0.08))
        bb:paintRect(x + px(0.22), y + px(0.22), px(0.56), thick, black())
        bb:paintRect(x + px(0.46), y + px(0.22), thick, px(0.40), black())
        disk(bb, x + px(0.50), y + px(0.74), math.max(3, px(0.06)))
    end
end

return WeatherIcon
