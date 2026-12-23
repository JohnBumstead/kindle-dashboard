-- Pixel layout for a portrait three-band screen.
-- Sizes come from the framebuffer KOReader reports. 758x1024 is the PW1 check.

local Layout = {}

local function clamp(value, lo, hi)
    value = math.floor(value)
    if value < lo then
        return lo
    end
    if value > hi then
        return hi
    end
    return value
end

function Layout.line_height(font_px)
    return math.floor(font_px * 1.25) + 6
end

function Layout.stack_height(font_sizes, gap)
    local height = 0
    for index, font_px in ipairs(font_sizes) do
        height = height + Layout.line_height(font_px)
        if index < #font_sizes then
            height = height + gap
        end
    end
    return height
end

function Layout.font_size_for_pixels(pixels, scale)
    if type(scale) ~= "number" or scale <= 0 then
        scale = 1
    end
    local size = math.floor(pixels / scale + 0.5)
    if size < 8 then
        size = 8
    end
    return size
end

-- Trusted clock is the time and the date. Zone text stays off this screen.
local function shrink_time(fonts, gap, limit, floor_px)
    local sizes = { fonts.time, fonts.body }
    while Layout.stack_height(sizes, gap) > limit and fonts.time > floor_px do
        fonts.time = fonts.time - 2
        sizes[1] = fonts.time
    end
    return Layout.stack_height(sizes, gap) <= limit
end

-- Invalid clock keeps the warning as the largest line.
local function shrink_warning(fonts, gap, limit)
    local sizes = { fonts.warning, fonts.body, fonts.medium, fonts.small, fonts.small }
    while Layout.stack_height(sizes, gap) > limit and (fonts.warning > 32 or fonts.medium > 20) do
        if fonts.warning > 32 then
            fonts.warning = fonts.warning - 2
        end
        if fonts.medium > 20 then
            fonts.medium = fonts.medium - 1
        end
        sizes[1] = fonts.warning
        sizes[3] = fonts.medium
    end
    return Layout.stack_height(sizes, gap) <= limit
end

function Layout.plan(screen_w, screen_h)
    screen_w = math.floor(tonumber(screen_w) or 0)
    screen_h = math.floor(tonumber(screen_h) or 0)
    if screen_w < 1 then
        screen_w = 1
    end
    if screen_h < 1 then
        screen_h = 1
    end

    local pad = clamp(screen_w * 0.055, 28, 48)
    local close_h = math.floor(screen_h * 0.07)
    if close_h < 64 then
        close_h = 64
    end
    if close_h > 80 then
        close_h = 80
    end
    if close_h > math.floor(screen_h * 0.22) then
        close_h = math.max(1, math.floor(screen_h * 0.22))
    end

    local rule = 1
    local body = screen_h - close_h - rule * 2
    if body < 3 then
        close_h = math.max(1, math.floor(screen_h / 5))
        body = math.max(3, screen_h - close_h - rule * 2)
    end
    local section = math.floor(body / 3)
    local extra = body - section * 3
    local heights = { section, section, section + extra }

    local y = 0
    local function band(height)
        local item = { x = 0, y = y, w = screen_w, h = height }
        y = y + height
        return item
    end

    local clock_band = band(heights[1])
    local rule_1 = band(rule)
    local weather_band = band(heights[2])
    local rule_2 = band(rule)
    local stocks_band = band(heights[3])
    local close_band = band(close_h)

    local gap = 10
    local clock_fonts = {
        title = clamp(clock_band.h * 0.07, 18, 24),
        time = clamp(clock_band.h * 0.46, 110, 140),
        body = clamp(clock_band.h * 0.12, 30, 40),
        small = clamp(clock_band.h * 0.052, 15, 20),
        warning = clamp(clock_band.h * 0.16, 36, 56),
        medium = clamp(clock_band.h * 0.11, 24, 40),
    }
    local clock_limit = clock_band.h - 8
    local clock_fits = shrink_time(clock_fonts, gap, clock_limit, 28)
    local warning_fits = shrink_warning(clock_fonts, gap, clock_limit)

    local weather_fonts = {
        title = 28,
        status = 72,
        body = 22,
        small = 16,
        hour = 20,
        hour_temp = 26,
        icon = 96,
    }
    local weather_row = math.max(
        weather_fonts.icon,
        Layout.line_height(weather_fonts.status),
        Layout.line_height(weather_fonts.body) * 2 + Layout.line_height(weather_fonts.small) * 2
    )
    local weather_stack = Layout.line_height(weather_fonts.title)
        + 8
        + weather_row
        + 8
        + Layout.line_height(weather_fonts.small)
        + 4
        + Layout.line_height(weather_fonts.small)
        + Layout.line_height(weather_fonts.hour)
        + Layout.line_height(weather_fonts.hour_temp)
    local weather_fits = weather_stack <= weather_band.h - 8

    -- Same size as the weather heading on every screen.
    local stock_title = weather_fonts.title
    local stock_body = clamp(stocks_band.h * 0.09, 22, 28)
    local stock_small = clamp(stock_body * 0.9, 14, 20)
    local stock_overhead = gap + Layout.line_height(stock_title) + Layout.line_height(stock_small) + 4
    local row_budget = stocks_band.h - stock_overhead
    local min_row = Layout.line_height(stock_body)
    local max_rows = math.floor(row_budget / math.max(1, min_row))
    if max_rows < 1 then
        max_rows = 1
    end
    if max_rows > 8 then
        max_rows = 8
    end
    local row_h = math.floor(row_budget / max_rows)
    while row_h < Layout.line_height(stock_body) and stock_body > 12 do
        stock_body = stock_body - 1
        stock_overhead = gap + Layout.line_height(stock_title) + Layout.line_height(stock_small) + 4
        row_budget = stocks_band.h - stock_overhead
        min_row = Layout.line_height(stock_body)
        max_rows = math.max(1, math.min(8, math.floor(row_budget / math.max(1, min_row))))
        row_h = math.floor(row_budget / max_rows)
    end
    if row_h < 1 then
        row_h = 1
    end
    local stocks_fit = row_h >= Layout.line_height(stock_body) - 2 and row_budget > 0

    return {
        screen_w = screen_w,
        screen_h = screen_h,
        pad = pad,
        gap = gap,
        portrait = screen_h >= screen_w,
        cramped = not (clock_fits and warning_fits and weather_fits and stocks_fit),
        sections = { clock_band, weather_band, stocks_band },
        rules = { rule_1, rule_2 },
        close = close_band,
        clock = clock_fonts,
        weather = weather_fonts,
        stocks = {
            title = stock_title,
            body = stock_body,
            small = stock_small,
            row_h = row_h,
            max_rows = max_rows,
        },
        close_font = clamp(close_band.h * 0.38, 22, 30),
        battery_font = clamp(close_band.h * 0.28, 16, 22),
    }
end

return Layout
