-- Stock quotes. The screen shows honest placeholders until a provider is registered.
-- A provider is Quotes.providers[id] = function(symbols) return rows end.
-- Each row is { text = "No data", timestamp = nil }. A timestamp is a unix
-- instant from the provider. This module does not invent prices or times.
-- Market hours are US equity hours in America/Chicago: 8:30 through 3:00,
-- Monday through Friday. That is 9:30 through 4:00 Eastern. The device clock
-- is the only time source.

local Zones = require("zones")

local Quotes = {
    INTERVAL = 15 * 60,
    OPEN_MIN = 8 * 60 + 30,
    CLOSE_MIN = 15 * 60,
}

function Quotes.in_session(timestamp)
    local snap = Zones.snapshot(timestamp, "America/Chicago")
    if not snap.readable then
        return false
    end
    if snap.weekday == "Saturday" or snap.weekday == "Sunday" then
        return false
    end
    local minute = snap.hour * 60 + snap.min
    return minute >= Quotes.OPEN_MIN and minute <= Quotes.CLOSE_MIN
end

function Quotes.due(now_ts, last_ts, open)
    if not open then
        return false
    end
    if type(last_ts) ~= "number" then
        return true
    end
    return now_ts - last_ts >= Quotes.INTERVAL
end

local INDEX_NAMES = {
    ["s&p 500"] = true,
    ["s&p500"] = true,
    ["spx"] = true,
    ["^gspc"] = true,
    ["gspc"] = true,
    ["nasdaq composite"] = true,
    ["nasdaq"] = true,
    ["^ixic"] = true,
    ["ixic"] = true,
    ["dow"] = true,
    ["dow jones"] = true,
    ["djia"] = true,
    ["^dji"] = true,
}

function Quotes.is_index(symbol)
    if type(symbol) ~= "string" then
        return false
    end
    local key = symbol:lower():gsub("%s+", " ")
    return INDEX_NAMES[key] == true
end

function Quotes.ticker(symbol)
    if Quotes.is_index(symbol) then
        return nil
    end
    if type(symbol) ~= "string" then
        return nil
    end
    local upper = symbol:upper()
    if not upper:match("^[A-Z][A-Z0-9%.%-]*$") or #upper > 10 then
        return nil
    end
    return upper
end

local PROXIES = {
    DIA = { name = "DJIA", via = "DIA" },
    ONEQ = { name = "NASDAQ", via = "ONEQ" },
    SPY = { name = "S&P 500", via = "SPY" },
}

function Quotes.proxy(symbol)
    local ticker = type(symbol) == "string" and symbol:upper() or nil
    local found = ticker and PROXIES[ticker] or nil
    if not found then
        return nil
    end
    return { name = found.name, via = found.via }
end

function Quotes.label(symbol)
    local proxy = Quotes.proxy(symbol)
    if proxy then
        return proxy.name
    end
    return symbol
end

function Quotes.format_percent(value)
    if type(value) ~= "number" then
        return nil
    end
    return string.format("%+.2f%%", value)
end

function Quotes.via_line(symbol, row)
    local proxy = Quotes.proxy(symbol)
    if not proxy then
        return nil
    end
    local parts = { "via " .. proxy.via }
    if row and type(row.feed) == "string" and row.feed ~= "" and row.text ~= "No data" then
        parts[#parts + 1] = row.feed
    end
    if row and type(row.stamp) == "string" and row.stamp ~= "" and row.text ~= "No data" then
        parts[#parts + 1] = row.stamp
    end
    return table.concat(parts, "  ")
end

function Quotes.present_row(symbol, parsed)
    if type(parsed) ~= "table" then
        return { symbol = symbol, text = "No data" }
    end
    if Quotes.proxy(symbol) then
        return {
            symbol = symbol,
            text = parsed.change or "No data",
            timestamp = parsed.timestamp,
            feed = parsed.feed,
        }
    end
    return {
        symbol = symbol,
        text = parsed.price or parsed.text or "No data",
        timestamp = parsed.timestamp,
        feed = parsed.feed,
    }
end

function Quotes.value_line(symbol, row)
    if Quotes.proxy(symbol) then
        local text = row and row.text or "No data"
        if text:find("%.%d") and not text:find("%", 1, true) then
            return "No data"
        end
        return text
    end
    return Quotes.line(row)
end

function Quotes.short_stamp(timestamp, zone_id, hour12)
    if type(timestamp) ~= "number" then
        return nil
    end
    local snap = Zones.snapshot(timestamp, zone_id or "America/Chicago")
    if not snap.readable then
        return nil
    end
    if hour12 then
        local suffix = snap.hour >= 12 and "p" or "a"
        local hour = snap.hour % 12
        if hour == 0 then
            hour = 12
        end
        return string.format("%d:%02d%s", hour, snap.min, suffix)
    end
    return string.format("%02d:%02d", snap.hour, snap.min)
end

function Quotes.redact(text, secrets)
    text = tostring(text or "")
    if type(secrets) ~= "table" then
        return text
    end
    for _, secret in ipairs(secrets) do
        if type(secret) == "string" and #secret >= 4 then
            local start = 1
            while true do
                local found = text:find(secret, start, true)
                if not found then
                    break
                end
                text = text:sub(1, found - 1) .. "•••" .. text:sub(found + #secret)
                start = found + 3
            end
        end
    end
    return text
end

function Quotes.key_line(settings)
    settings = settings or {}
    local finnhub = (type(settings.finnhub_token) == "string" and settings.finnhub_token ~= "") and "saved" or "not set"
    local alpaca = (type(settings.alpaca_key) == "string" and settings.alpaca_key ~= ""
        and type(settings.alpaca_secret) == "string" and settings.alpaca_secret ~= "") and "saved" or "not set"
    return "Finnhub key  " .. finnhub .. "\nAlpaca key  " .. alpaca
end

function Quotes.secrets(settings)
    settings = settings or {}
    return { settings.finnhub_token, settings.alpaca_key, settings.alpaca_secret }
end

Quotes.providers = {
    none = function(symbols)
        local rows = {}
        for _ = 1, #symbols do
            rows[#rows + 1] = { text = "No data" }
        end
        return rows
    end,
}

function Quotes.fetch(provider_id, symbols, zone_id, hour12)
    local provider = Quotes.providers[provider_id] or Quotes.providers.none
    local raw = provider(symbols or {})
    local rows = {}
    for index, symbol in ipairs(symbols or {}) do
        local item = type(raw) == "table" and raw[index] or nil
        item = type(item) == "table" and item or {}
        local stamp
        if type(item.timestamp) == "number" then
            local snap = Zones.snapshot(item.timestamp, zone_id or "America/Chicago")
            if snap.readable then
                stamp = hour12 and snap.time_12 or snap.time_24
            end
        end
        rows[index] = {
            symbol = symbol,
            text = type(item.text) == "string" and item.text or "No data",
            stamp = stamp,
        }
    end
    return rows
end

function Quotes.line(row)
    local text = row and row.text or "No data"
    if text == "No data" then
        return text
    end
    local extra = {}
    if row and type(row.feed) == "string" and row.feed ~= "" then
        extra[#extra + 1] = row.feed
    end
    if row and type(row.stamp) == "string" and row.stamp ~= "" then
        extra[#extra + 1] = row.stamp
    end
    if #extra == 0 then
        return text
    end
    return text .. "  " .. table.concat(extra, "  ")
end

return Quotes
