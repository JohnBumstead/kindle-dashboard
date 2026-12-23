-- Fixed screen text and default values for the dashboard.
-- Placeholder strings such as "No data" show until real weather or quotes arrive.
-- Nothing here is a measurement or a quote.
local Placeholders = {
    menu_name = "Kindle Dashboard",
    menu_description = "Full-screen clock, weather, and battery meter. Optional stock prices need a free Finnhub API key. Location, timezone, and units are settings.",
    clock_title = "Central",
    warning_title = "Set device time",
    warning_unread = "Device clock is unreadable. Not corrected.",
    details_intro = "The time comes from the Kindle clock. It is not set from the network.",
    dst_none_line = "This timezone does not use daylight saving.",
    dst_us_line = "Daylight saving uses the US rules in force since 2007.",
    dst_uk_line = "Daylight saving follows the UK rules: clocks go forward on the last Sunday in March and back on the last Sunday in October.",
    dst_eu_line = "Daylight saving follows the EU rules: clocks change on the last Sunday in March and the last Sunday in October.",
    awake_held = "Idle sleep is held off until Close.",
    awake_already = "Idle sleep was already held off.",
    awake_unchanged = "Idle sleep is not changed here.",
    wake_limit = "Does not wake a sleeping Kindle. The minute redraw runs only while the device is already awake.",
    weather_title = "Minneapolis weather",
    weather_connected = "Not connected",
    weather_configured = "Not configured",
    stocks_title = "Stocks",
    stocks_connected = "Not connected",
    stock_value = "No data",
    close = "Close",
    charge = "Charge",
    swipe_hint = "Swipe down or tap Close",
    stocks = {
        { symbol = "TSLA", name = "TSLA" },
        { symbol = "RIVN", name = "RIVN" },
        { symbol = "DIA", name = "DJIA" },
        { symbol = "ONEQ", name = "NASDAQ" },
        { symbol = "SPY", name = "S&P 500" },
    },
}

-- zone is an entry from Zones.list, or nil when the zone is unknown.
function Placeholders.details_intro_for(zone)
    if zone and zone.label and zone.label ~= "" then
        if zone.id == "UTC" then
            return "UTC comes from the Kindle clock. It is not set from the network."
        end
        return zone.label .. " time comes from the Kindle clock. It is not set from the network."
    end
    return Placeholders.details_intro
end

function Placeholders.dst_line_for(zone)
    if not zone then
        return nil
    end
    if not zone.dst_offset then
        return Placeholders.dst_none_line
    end
    if zone.id:find("^America/") then
        return Placeholders.dst_us_line
    end
    if zone.id == "Europe/London" then
        return Placeholders.dst_uk_line
    end
    if zone.id:find("^Europe/") then
        return Placeholders.dst_eu_line
    end
    return nil
end

function Placeholders.warning_detail(device_utc)
    if not device_utc or device_utc == "" then
        return Placeholders.warning_unread
    end
    return "Kindle UTC " .. device_utc .. ". Not corrected."
end

function Placeholders.clock_note(abbr)
    if abbr and abbr ~= "" then
        return abbr .. "  ·  device clock"
    end
    return "Device clock"
end

return Placeholders
