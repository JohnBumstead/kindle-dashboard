-- Middle band: centered title, then icon | temperature | conditions, then one forecast row.

local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local LineWidget = require("ui/widget/linewidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local CenterContainer = require("ui/widget/container/centercontainer")
local WeatherIcon = require("weathericon")
local Layout = require("layout")

local WeatherView = {}

local function line(px)
    return Layout.line_height(px)
end

local function fixed_line(ui, text, px, role, width, bold)
    return CenterContainer:new{
        dimen = Geom:new{ w = width, h = line(px) },
        ui:text(text, px, role, width, bold),
    }
end

local function wrap_two(text, px, max_w)
    text = text or ""
    local limit = math.floor(max_w / math.max(8, px * 0.58))
    if limit < 8 then
        limit = 8
    end
    if #text <= limit then
        return { text }
    end
    local words = {}
    for word in text:gmatch("%S+") do
        words[#words + 1] = word
    end
    local lines = { "" }
    for _, word in ipairs(words) do
        local current = lines[#lines]
        local candidate = current == "" and word or (current .. " " .. word)
        if #candidate <= limit or current == "" then
            lines[#lines] = candidate
        elseif #lines == 1 then
            lines[2] = word
        else
            lines[2] = lines[2] .. " " .. word
        end
    end
    if lines[2] and #lines[2] > limit then
        lines[2] = lines[2]:sub(1, limit - 1) .. "…"
    end
    return lines
end

local function column(ui, fonts, hour, width, slot)
    local group = VerticalGroup:new{ align = "center" }
    local rows = {
        CenterContainer:new{
            dimen = Geom:new{ w = width, h = line(fonts.small) },
            ui:text(hour.day or "", fonts.small, "weather_day_" .. slot, width, false),
        },
        CenterContainer:new{
            dimen = Geom:new{ w = width, h = line(fonts.hour) },
            ui:text(hour.label or "", fonts.hour, "weather_hour_" .. slot, width, false),
        },
        CenterContainer:new{
            dimen = Geom:new{ w = width, h = line(fonts.hour_temp) },
            ui:text(hour.temp or "", fonts.hour_temp, "weather_temp_" .. slot, width, true),
        },
    }
    for index, row in ipairs(rows) do
        group[index] = row
    end
    return group
end

local function wrap_obs(text, px, max_w)
    text = text or ""
    if text == "" then
        return { "" }
    end
    if #text * px * 0.62 <= max_w then
        return { text }
    end
    local left, right = text:match("^(.-)%s+·%s+(.*)$")
    if left and left ~= "" and right and right ~= "" then
        return { left, right }
    end
    return wrap_two(text, px, max_w)
end

-- One string, one font, centered in the cell. The degree sign stays part of
-- the measured width so the whole reading sits between the divider bars.
local function centered_temp(ui, text, px, width, height)
    return CenterContainer:new{
        dimen = Geom:new{ w = width, h = height },
        ui:text(text or "--", px, "weather_temp", width, true),
    }
end

local function bar(height)
    return LineWidget:new{
        dimen = Geom:new{ w = 2, h = height },
        background = Blitbuffer.COLOR_BLACK,
    }
end

function WeatherView.build(ui, plan, view)
    local band = plan.sections[2]
    local fonts = plan.weather
    local width = band.w
    view = view or {
        status = "offline",
        message = "No Wi-Fi",
        detail = "Turn on Wi-Fi, then tap here",
        place = "Weather",
    }
    local place = view.place or "Weather"
    local title = place:lower() == "weather" and "Weather" or (place .. " Weather")
    local group = VerticalGroup:new{ align = "center" }
    local items = {}

    if view.status ~= "ready" then
        local detail_lines = wrap_two(view.detail or "Tap to try again", fonts.body, width - plan.pad * 2)
        local message_px = 36
        local block = line(fonts.title) + 16 + line(message_px) + 10 + line(fonts.body) * #detail_lines
        local top = math.floor((band.h - block) / 2)
        if top < 8 then
            top = 8
        end
        local detail = VerticalGroup:new{ align = "center" }
        detail[1] = fixed_line(ui, detail_lines[1] or "", fonts.body, "weather_detail", width - plan.pad * 2, false)
        if detail_lines[2] then
            detail[2] = fixed_line(ui, detail_lines[2], fonts.body, "weather_detail_2", width - plan.pad * 2, false)
        end
        items = {
            VerticalSpan:new{ width = top },
            CenterContainer:new{
                dimen = Geom:new{ w = width, h = line(fonts.title) },
                ui:text(title, fonts.title, "weather_title", width - plan.pad * 2, true),
            },
            VerticalSpan:new{ width = 16 },
            CenterContainer:new{
                dimen = Geom:new{ w = width, h = line(message_px) },
                ui:text(view.message or "Could not reach NWS", message_px, "weather_message", width - plan.pad * 2, true),
            },
            VerticalSpan:new{ width = 10 },
            detail,
        }
    else
        local bar_w = 2
        local temp_w = math.floor(width * 0.26)
        if temp_w % 2 ~= 0 then
            temp_w = temp_w - 1
        end
        local side = math.floor((width - temp_w - bar_w * 2) / 2)
        local words_w = side
        local condition_lines = wrap_two(view.condition or "", fonts.body, words_w - 12)
        local obs_lines = wrap_obs(view.obs_line or "", fonts.small, words_w - 12)
        local row_h = math.max(fonts.icon, line(fonts.status), line(fonts.body) * #condition_lines + line(fonts.small) * #obs_lines)
        local block = line(fonts.title) + 8 + row_h + 8 + line(fonts.small) + 4
            + line(fonts.small) + line(fonts.hour) + line(fonts.hour_temp)
        local top = math.floor((band.h - block) / 2)
        if top < 4 then
            top = 4
        end
        local icon = WeatherIcon:new{ kind = view.icon or "unknown", size = fonts.icon }
        icon.role = "weather_icon"
        local words = VerticalGroup:new{ align = "center" }
        words[1] = fixed_line(ui, condition_lines[1] or "", fonts.body, "weather_condition", words_w - 8, false)
        if condition_lines[2] then
            words[2] = fixed_line(ui, condition_lines[2], fonts.body, "weather_condition_2", words_w - 8, false)
        end
        for index, obs_text in ipairs(obs_lines) do
            local role = index == 1 and "weather_obs" or "weather_obs_2"
            words[#words + 1] = fixed_line(ui, obs_text, fonts.small, role, words_w - 16, false)
        end
        local row = HorizontalGroup:new{ align = "center" }
        row[1] = CenterContainer:new{ dimen = Geom:new{ w = side, h = row_h }, icon }
        row[2] = bar(row_h)
        row[3] = centered_temp(ui, view.temp_text or "--", fonts.status, temp_w, row_h)
        row[4] = bar(row_h)
        row[5] = CenterContainer:new{ dimen = Geom:new{ w = side, h = row_h }, words }
        local hours = {}
        for index, hour in ipairs(view.hours or {}) do
            if index <= 6 then
                hours[#hours + 1] = hour
            end
        end
        items = {
            VerticalSpan:new{ width = top },
            CenterContainer:new{
                dimen = Geom:new{ w = width, h = line(fonts.title) },
                ui:text(title, fonts.title, "weather_title", width - plan.pad * 2, true),
            },
            VerticalSpan:new{ width = 8 },
            row,
            VerticalSpan:new{ width = 8 },
            CenterContainer:new{
                dimen = Geom:new{ w = width, h = line(fonts.small) },
                ui:text(view.forecast_line or "NWS hourly forecast", fonts.small, "weather_forecast", width - plan.pad * 2, false),
            },
        }
        if #hours > 0 then
            local per = math.floor(width / #hours)
            local strip = HorizontalGroup:new{ align = "center" }
            for index, hour in ipairs(hours) do
                strip[index] = column(ui, fonts, hour, per, index)
            end
            items[#items + 1] = VerticalSpan:new{ width = 4 }
            items[#items + 1] = strip
        end
    end
    for index, item in ipairs(items) do
        group[index] = item
    end
    return group
end

return WeatherView
