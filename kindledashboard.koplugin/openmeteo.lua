-- Open-Meteo forecast, used when the National Weather Service cannot be reached.
-- No key. Certificate verification stays on. The forecast is labeled Open-Meteo.

local Json = require("jsonmini")

local OpenMeteo = {}

function OpenMeteo.url(latitude, longitude, timezone)
    local zone = (timezone or "UTC"):gsub("[^%w%+%-%._/]", "")
    zone = zone:gsub("([^%w%-%._])", function(char)
        return string.format("%%%02X", char:byte())
    end)
    return string.format(
        "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&current=temperature_2m,weather_code&hourly=temperature_2m,weather_code&temperature_unit=celsius&timezone=%s&forecast_days=2&timeformat=unixtime",
        latitude, longitude, zone
    )
end

function OpenMeteo.condition(code)
    code = tonumber(code)
    if not code then
        return "Unknown condition"
    end
    if code == 0 then return "Clear" end
    if code == 1 or code == 2 then return "Partly cloudy" end
    if code == 3 then return "Overcast" end
    if code == 45 or code == 48 then return "Fog" end
    if code == 56 or code == 57 or code == 66 or code == 67 then return "Freezing rain" end
    if code == 71 or code == 73 or code == 75 or code == 77 or code == 85 or code == 86 then return "Snow" end
    if code == 95 or code == 96 or code == 99 then return "Thunderstorm" end
    if code == 51 or code == 53 or code == 55 or code == 61 or code == 63 or code == 65
        or code == 80 or code == 81 or code == 82 then
        return "Rain"
    end
    return "Unknown condition"
end

function OpenMeteo.parse(body)
    local data = Json.decode(body)
    if type(data) ~= "table" then
        return nil
    end
    local current = data.current or {}
    local hourly = data.hourly or {}
    local times = hourly.time
    local temps = hourly.temperature_2m
    if type(times) ~= "table" or type(temps) ~= "table" then
        return nil
    end
    local hours = {}
    for index, stamp in ipairs(times) do
        local temp = temps[index]
        if type(stamp) == "number" and type(temp) == "number" then
            local codes = hourly.weather_code
            hours[#hours + 1] = {
                start_ts = stamp,
                end_ts = stamp + 3600,
                temp = temp,
                unit = "C",
                text = OpenMeteo.condition(type(codes) == "table" and codes[index] or nil),
            }
        end
    end
    if #hours == 0 then
        return nil
    end
    local observation
    if type(current.temperature_2m) == "number" then
        observation = {
            text = OpenMeteo.condition(current.weather_code),
            timestamp = type(current.time) == "number" and current.time or nil,
            temp_c = current.temperature_2m,
            temp_unit = "C",
        }
    end
    return { observation = observation, hours = hours }
end

function OpenMeteo.fetch(get, latitude, longitude, timezone)
    local url = OpenMeteo.url(latitude, longitude, timezone)
    local code, body, kind, detail = get(url)
    if kind and kind ~= "http" then
        return {
            kind = kind,
            message = kind,
            detail = detail,
            endpoint = url,
            http_status = code,
            source = "open-meteo",
        }
    end
    if code ~= 200 or type(body) ~= "string" then
        return {
            kind = "http",
            message = "HTTP " .. tostring(code or "?"),
            detail = detail or ("HTTP " .. tostring(code)),
            endpoint = url,
            http_status = code,
            source = "open-meteo",
        }
    end
    local parsed = OpenMeteo.parse(body)
    if not parsed then
        return {
            kind = "parse",
            message = "Open-Meteo reply was not usable",
            detail = "The Open-Meteo forecast could not be read",
            endpoint = url,
            http_status = code,
            source = "open-meteo",
        }
    end
    return {
        kind = "ok",
        source = "open-meteo",
        observation = parsed.observation,
        hours = parsed.hours,
        endpoint = url,
    }
end

return OpenMeteo
