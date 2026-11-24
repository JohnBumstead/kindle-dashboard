-- Fixed copy for the first prototype.
-- Weather and stock values are placeholders. Nothing here is a measurement or a quote.
local Placeholders = {
    menu_name = "Kindle Dashboard",
    menu_description = "Full-screen clock and US National Weather Service conditions. Stocks stay blank. Location, timezone, and units are settings.",
    clock_title = "Central",
    warning_title = "Set device time",
    warning_unread = "Device clock is unreadable. Not corrected.",
    details_intro = "Central time comes from the Kindle clock. It is not set from the network.",
    dst_rules_line = "Daylight saving uses the US rules in force since 2007.",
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
