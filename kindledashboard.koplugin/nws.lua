-- National Weather Service (api.weather.gov) for places it covers.
-- The grid, station, and forecast URLs come from the points response.
-- This file does not open a network connection.

local Json = require("jsonmini")
local Zones = require("zones")

local Nws = {
    USER_AGENT = "centralboard (KOReader plugin; public weather display)",
    STALE_SECONDS = 20 * 60,
    HOUR_SLOTS = 6,
}

function Nws.points_url(latitude, longitude)
    return string.format("https://api.weather.gov/points/%.4f,%.4f", latitude, longitude)
end

function Nws.parse_iso(text)
    if type(text) ~= "string" then
        return nil
    end
    local year, month, day, hour, min, sec, sign, oh, om =
        text:match("^(%d+)%-(%d+)%-(%d+)T(%d+):(%d+):(%d+)([%+%-])(%d+):(%d+)")
    if not year then
        year, month, day, hour, min, sec = text:match("^(%d+)%-(%d+)%-(%d+)T(%d+):(%d+):(%d+)Z$")
        sign, oh, om = "+", "0", "0"
    end
    if not year then
        return nil
    end
    local ts = Zones.utc_timestamp(tonumber(year), tonumber(month), tonumber(day), tonumber(hour), tonumber(min), tonumber(sec))
    local minutes = tonumber(oh) * 60 + tonumber(om)
    if sign == "-" then minutes = -minutes end
    return ts - minutes * 60
end

function Nws.c_to_f(celsius)
    return celsius * 9 / 5 + 32
end

function Nws.display_temp(value, unit, want_f)
    if type(value) ~= "number" then
        return nil
    end
    local fahrenheit = value
    if unit == "C" or unit == "c" or unit == "wmoUnit:degC" then
        fahrenheit = Nws.c_to_f(value)
    end
    if want_f then
        return math.floor(fahrenheit + 0.5)
    end
    return math.floor((fahrenheit - 32) * 5 / 9 + 0.5)
end

function Nws.condition_icon(text)
    if type(text) ~= "string" or text == "" then
        return "unknown"
    end
    local sample = text:lower()
    if sample:find("thunder", 1, true) then return "storm" end
    if sample:find("freezing", 1, true) or sample:find("sleet", 1, true) or sample:find("ice pellet", 1, true) then return "mix" end
    if sample:find("snow", 1, true) and sample:find("rain", 1, true) then return "mix" end
    if sample:find("snow", 1, true) or sample:find("flurr", 1, true) or sample:find("blizzard", 1, true) then return "snow" end
    if sample:find("shower", 1, true) then return "showers" end
    if sample:find("rain", 1, true) or sample:find("drizzle", 1, true) then return "rain" end
    if sample:find("fog", 1, true) or sample:find("mist", 1, true) then return "fog" end
    if sample:find("wind", 1, true) or sample:find("breezy", 1, true) then return "wind" end
    if sample:find("partly", 1, true) then return "partly" end
    if sample:find("mostly cloudy", 1, true) or sample:find("overcast", 1, true) or sample:find("cloudy", 1, true) then return "cloudy" end
    if sample:find("sunny", 1, true) or sample:find("clear", 1, true) or sample:find("fair", 1, true) then return "clear" end
    return "unknown"
end

function Nws.parse_points(body)
    local data = Json.decode(body)
    local props = data and data.properties
    if type(props) ~= "table" or type(props.forecastHourly) ~= "string" then
        return nil
    end
    local relative = props.relativeLocation and props.relativeLocation.properties or {}
    return {
        hourly_url = props.forecastHourly,
        stations_url = props.observationStations,
        grid = string.format("%s %s,%s", tostring(props.gridId), tostring(props.gridX), tostring(props.gridY)),
        city = relative.city,
        state = relative.state,
    }
end

function Nws.parse_stations(body)
    local data = Json.decode(body)
    local features = data and data.features
    if type(features) ~= "table" or not features[1] then
        return nil
    end
    local props = features[1].properties or {}
    local id = props.stationIdentifier
    if type(id) ~= "string" then
        return nil
    end
    return {
        id = id,
        name = props.name,
        observation_url = "https://api.weather.gov/stations/" .. id .. "/observations/latest",
    }
end

function Nws.parse_observation(body)
    local data = Json.decode(body)
    local props = data and data.properties
    if type(props) ~= "table" then
        return nil
    end
    local temp = props.temperature or {}
    return {
        text = props.textDescription,
        timestamp = Nws.parse_iso(props.timestamp),
        temp_c = temp.value,
        temp_unit = "C",
    }
end

function Nws.parse_hourly(body)
    local data = Json.decode(body)
    local props = data and data.properties
    local periods = props and props.periods
    if type(periods) ~= "table" then
        return nil
    end
    local hours = {}
    for _, period in ipairs(periods) do
        local start_ts = Nws.parse_iso(period.startTime)
        local end_ts = Nws.parse_iso(period.endTime)
        if start_ts and type(period.temperature) == "number" then
            hours[#hours + 1] = {
                start_ts = start_ts,
                end_ts = end_ts,
                temp = period.temperature,
                unit = period.temperatureUnit or "F",
                text = period.shortForecast or "",
            }
        end
    end
    return hours
end

function Nws.outside_coverage(code, body)
    if code == 404 then
        return true
    end
    if type(body) == "string" and body:find("InvalidPoint", 1, true) then
        return true
    end
    return false
end

local function temp_text(number)
    if not number then
        return "--"
    end
    return string.format("%d°", number)
end

function Nws.present(bundle, now_ts, zone_id, units, place_name)
    local want_f = units ~= "C"
    local view = {
        status = "ready",
        place = place_name or "Weather",
        source = "NWS",
        icon = "unknown",
        hours = {},
    }
    if bundle.kind == "offline" then
        view.status = "offline"
        view.message = "Wi-Fi not connected"
        view.detail = "Turn on Wi-Fi, then tap here"
        return view
    end
    if bundle.kind == "outside" then
        view.status = "outside"
        view.message = "Outside NWS coverage"
        view.detail = "The National Weather Service covers the United States. No forecast was filled in."
        return view
    end
    if bundle.kind ~= "ok" then
        local Tls = require("tlsfetch")
        view.status = "error"
        view.message = bundle.message or Tls.short(bundle.kind, bundle.http_status)
        view.detail = bundle.detail or "Tap to try again"
        view.endpoint = bundle.endpoint
        return view
    end

    local observation = bundle.observation
    if observation and observation.timestamp then
        local shown = Nws.display_temp(observation.temp_c, "C", want_f)
        local when = Zones.snapshot(observation.timestamp, zone_id)
        local age = now_ts - observation.timestamp
        local delayed = age > Nws.STALE_SECONDS
        view.temp_text = temp_text(shown)
        view.condition = observation.text or "Unknown condition"
        view.icon = Nws.condition_icon(view.condition)
        local now_local = Zones.snapshot(now_ts, zone_id)
        if view.icon == "clear" and now_local.readable and (now_local.hour >= 19 or now_local.hour < 6) then
            view.icon = "moon"
        end
        if when.readable then
            local clock = want_f and when.time_12 or when.time_24
            if units == "C" then
                clock = when.time_12
            end
            -- Clock style follows the board, not the temperature unit.
            view.obs_clock_12 = when.time_12
            view.obs_clock_24 = when.time_24
            view.obs_line = "Observed " .. when.time_12
            if delayed then
                view.obs_line = view.obs_line .. "  ·  delayed"
                view.delayed = true
            end
            view._obs_12 = when.time_12
            view._obs_24 = when.time_24
        end
        view.observed_ts = observation.timestamp
    end

    local kept = {}
    for _, hour in ipairs(bundle.hours or {}) do
        if hour.end_ts and hour.end_ts > now_ts then
            kept[#kept + 1] = hour
        end
        if #kept >= Nws.HOUR_SLOTS then
            break
        end
    end
    local previous_day = nil
    for _, hour in ipairs(kept) do
        local local_time = Zones.snapshot(hour.start_ts, zone_id)
        local shown = Nws.display_temp(hour.temp, hour.unit, want_f)
        local day_key = string.format("%04d-%02d-%02d", local_time.year, local_time.month, local_time.day)
        local day_label = nil
        if previous_day and previous_day ~= day_key then
            day_label = string.format("%s %d", local_time.weekday:sub(1, 3), local_time.day)
        end
        previous_day = day_key
        view.hours[#view.hours + 1] = {
            label_12 = Zones.hour_tick(local_time.hour, true),
            label_24 = Zones.hour_tick(local_time.hour, false),
            temp = temp_text(shown),
            day = day_label,
            icon = Nws.condition_icon(hour.text),
        }
    end
    if not view.temp_text and view.hours[1] then
        view.temp_text = view.hours[1].temp
        view.condition = "Forecast"
        view.icon = view.hours[1].icon
        view.obs_line = "No observation yet"
    end
    if view.icon == "unknown" and view.hours[1] then
        view.icon = view.hours[1].icon
    end
    if bundle.source == "open-meteo" then
        view.source = "open-meteo"
        view.forecast_line = bundle.nws_failure and "Open-Meteo  ·  NWS unreachable" or "Open-Meteo hourly forecast"
    else
        view.source = "nws"
        view.forecast_line = "NWS hourly forecast"
    end
    return view
end

function Nws.apply_clock_style(view, hour12)
    if not view then
        return view
    end
    if view._obs_12 then
        local clock = hour12 and view._obs_12 or view._obs_24
        view.obs_line = "Observed " .. clock
        if view.delayed then
            view.obs_line = view.obs_line .. "  ·  delayed"
        end
    end
    for _, hour in ipairs(view.hours or {}) do
        local styled = hour12 and hour.label_12 or hour.label_24
        if styled then
            hour.label = styled
        end
    end
    return view
end

local function failed(url, code, kind, detail, message)
    local Tls = require("tlsfetch")
    return {
        kind = kind or "network",
        message = message or Tls.short(kind, code),
        detail = detail or message,
        endpoint = url,
        http_status = code,
        source = "nws",
    }
end

function Nws.fetch_bundle(get, latitude, longitude)
    local points_url = Nws.points_url(latitude, longitude)
    local code, body, err, detail = get(points_url)
    if Nws.outside_coverage(code, body) then
        return { kind = "outside", endpoint = points_url, http_status = code, source = "nws" }
    end
    if err then
        return failed(points_url, code, err, detail)
    end
    if code ~= 200 or type(body) ~= "string" then
        return failed(points_url, code, "http", detail)
    end
    local points = Nws.parse_points(body)
    if not points or not points.stations_url then
        return failed(points_url, code, "parse", "The points reply had no forecast link", "NWS reply was not usable")
    end
    local station_code, station_body, station_err, station_detail = get(points.stations_url)
    if station_err and station_err ~= "http" then
        return failed(points.stations_url, station_code, station_err, station_detail)
    end
    local station = station_code == 200 and Nws.parse_stations(station_body) or nil
    local observation
    if station then
        local obs_code, obs_body, obs_err, obs_detail = get(station.observation_url)
        if obs_err and obs_err ~= "http" then
            return failed(station.observation_url, obs_code, obs_err, obs_detail)
        end
        if obs_code == 200 then
            observation = Nws.parse_observation(obs_body)
            if observation then
                observation.station = station.id
            end
        end
    end
    local hour_code, hour_body, hour_err, hour_detail = get(points.hourly_url)
    if hour_err then
        return failed(points.hourly_url, hour_code, hour_err, hour_detail)
    end
    if hour_code ~= 200 then
        return failed(points.hourly_url, hour_code, "http", hour_detail, "Could not read the hourly forecast")
    end
    local hours = Nws.parse_hourly(hour_body)
    if not hours then
        return failed(points.hourly_url, hour_code, "parse", "The hourly reply could not be read", "NWS reply was not usable")
    end
    return {
        kind = "ok",
        source = "nws",
        observation = observation,
        hours = hours,
        grid = points.grid,
        station = station and station.id or nil,
        endpoint = points_url,
    }
end

function Nws.fetch_with_fallback(get, latitude, longitude, timezone)
    local primary = Nws.fetch_bundle(get, latitude, longitude)
    if primary.kind == "ok" then
        return primary
    end
    local OpenMeteo = require("openmeteo")
    local fallback = OpenMeteo.fetch(get, latitude, longitude, timezone)
    if fallback.kind == "ok" then
        fallback.nws_failure = {
            kind = primary.kind,
            message = primary.message,
            detail = primary.detail,
            endpoint = primary.endpoint,
            http_status = primary.http_status,
        }
        return fallback
    end
    primary.fallback_detail = fallback.detail
    primary.fallback_endpoint = fallback.endpoint
    return primary
end

return Nws
