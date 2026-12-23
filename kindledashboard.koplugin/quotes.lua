-- Stock quotes. The screen shows honest placeholders until a provider is registered.
-- A provider is Quotes.providers[id] = function(symbols) return rows end.
-- Each row is { text = "No data", timestamp = nil }. A timestamp is a unix
-- instant from the provider. This module does not invent prices or times.
-- Market hours are US equity hours in America/Chicago: 8:30 through 3:00,
-- Monday through Friday. That is 9:30 through 4:00 Eastern. NYSE full-day
-- holidays are closed, and early-close days end at 12:00 (1:00 Eastern).
-- Holidays are computed from rules, so no yearly list needs updating.
-- The device clock is the only time source.

local Zones = require("zones")

local Quotes = {
    INTERVAL = 15 * 60,
    OPEN_MIN = 8 * 60 + 30,
    CLOSE_MIN = 15 * 60,
    EARLY_CLOSE_MIN = 12 * 60,
}

local MONTH_DAYS = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
local SAKAMOTO = { 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 }

local function is_leap(year)
    if year % 400 == 0 then return true end
    if year % 100 == 0 then return false end
    return year % 4 == 0
end

local function days_in_month(year, month)
    if month == 2 and is_leap(year) then return 29 end
    return MONTH_DAYS[month]
end

-- 0 = Sunday ... 6 = Saturday
local function weekday_of(year, month, day)
    local y = year
    if month < 3 then y = y - 1 end
    local w = y + math.floor(y / 4) - math.floor(y / 100) + math.floor(y / 400)
    return (w + SAKAMOTO[month] + day) % 7
end

-- Day of month of the nth given weekday. n = -1 means the last one.
local function nth_weekday(year, month, wday, n)
    if n > 0 then
        local first = weekday_of(year, month, 1)
        return 1 + (wday - first) % 7 + (n - 1) * 7
    end
    local last = days_in_month(year, month)
    return last - (weekday_of(year, month, last) - wday) % 7
end

-- Western Easter Sunday (anonymous Gregorian algorithm). Returns month, day.
local function easter(year)
    local a = year % 19
    local b = math.floor(year / 100)
    local c = year % 100
    local d = math.floor(b / 4)
    local e = b % 4
    local f = math.floor((b + 8) / 25)
    local g = math.floor((b - f + 1) / 3)
    local h = (19 * a + b - d - g + 15) % 30
    local i = math.floor(c / 4)
    local k = c % 4
    local l = (32 + 2 * e + 2 * i - h - k) % 7
    local m = math.floor((a + 11 * h + 22 * l) / 451)
    local month = math.floor((h + l - 7 * m + 114) / 31)
    local day = ((h + l - 7 * m + 114) % 31) + 1
    return month, day
end

-- A fixed-date holiday on a Saturday is observed the Friday before, and one
-- on a Sunday the Monday after. Returns month, day, or nil when not observed.
local function observed(year, month, day, allow_friday)
    local w = weekday_of(year, month, day)
    if w == 6 then
        if not allow_friday then
            return nil
        end
        if day == 1 then
            -- Friday falls in the previous month.
            local pm = month == 1 and 12 or month - 1
            return pm, days_in_month(year, pm)
        end
        return month, day - 1
    end
    if w == 0 then
        if day == days_in_month(year, month) then
            return month == 12 and 1 or month + 1, 1
        end
        return month, day + 1
    end
    return month, day
end

local holiday_cache = {}

-- Set of NYSE full-day holidays that fall inside the given calendar year,
-- keyed month * 100 + day. Values are names.
local function holidays_for(year)
    if holiday_cache[year] then
        return holiday_cache[year]
    end
    local set = {}
    local function add(month, day, name)
        if month and day then
            set[month * 100 + day] = name
        end
    end
    -- New Year's Day on a Saturday is not observed on the Friday before.
    local m, d = observed(year, 1, 1, false)
    add(m, d, "New Year's Day")
    add(1, nth_weekday(year, 1, 1, 3), "Martin Luther King Jr. Day")
    add(2, nth_weekday(year, 2, 1, 3), "Presidents Day")
    local em, ed = easter(year)
    ed = ed - 2
    if ed < 1 then
        em = em - 1
        ed = ed + days_in_month(year, em)
    end
    add(em, ed, "Good Friday")
    add(5, nth_weekday(year, 5, 1, -1), "Memorial Day")
    if year >= 2022 then
        m, d = observed(year, 6, 19, true)
        add(m, d, "Juneteenth")
    end
    m, d = observed(year, 7, 4, true)
    add(m, d, "Independence Day")
    add(9, nth_weekday(year, 9, 1, 1), "Labor Day")
    add(11, nth_weekday(year, 11, 4, 4), "Thanksgiving")
    m, d = observed(year, 12, 25, true)
    add(m, d, "Christmas")
    holiday_cache[year] = set
    return set
end

-- Name of the NYSE holiday on this date, or nil.
function Quotes.holiday(year, month, day)
    return holidays_for(year)[month * 100 + day]
end

-- True on Monday through Friday when the NYSE is not closed for a holiday.
function Quotes.is_trading_day(year, month, day)
    local w = weekday_of(year, month, day)
    if w == 0 or w == 6 then
        return false
    end
    return Quotes.holiday(year, month, day) == nil
end

-- True on trading days that close early: July 3, the day after Thanksgiving,
-- and December 24.
function Quotes.is_early_close(year, month, day)
    if not Quotes.is_trading_day(year, month, day) then
        return false
    end
    if month == 7 and day == 3 then
        return true
    end
    if month == 12 and day == 24 then
        return true
    end
    if month == 11 and day == nth_weekday(year, 11, 4, 4) + 1 then
        return true
    end
    return false
end

-- Minutes after midnight (Chicago) when the session ends on this date.
function Quotes.close_minute(year, month, day)
    if Quotes.is_early_close(year, month, day) then
        return Quotes.EARLY_CLOSE_MIN
    end
    return Quotes.CLOSE_MIN
end

function Quotes.in_session(timestamp)
    local snap = Zones.snapshot(timestamp, "America/Chicago")
    if not snap.readable then
        return false
    end
    if not Quotes.is_trading_day(snap.year, snap.month, snap.day) then
        return false
    end
    local minute = snap.hour * 60 + snap.min
    return minute >= Quotes.OPEN_MIN and minute <= Quotes.close_minute(snap.year, snap.month, snap.day)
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

local function chicago_civil_ts(year, month, day, hour, min, sec)
    local result = Zones.local_to_utc("America/Chicago", year, month, day, hour, min, sec)
    if result.kind == "ok" then
        return result.ts
    end
    return nil
end

-- Most recent official close at or before timestamp: 15:00 America/Chicago,
-- or 12:00 on an early-close day, on the latest trading day whose close has
-- already been reached.
function Quotes.last_session_close(timestamp)
    local snap = Zones.snapshot(timestamp, "America/Chicago")
    if not snap.readable then
        return nil
    end
    local year, month, day = snap.year, snap.month, snap.day
    local minute = snap.hour * 60 + snap.min
    if Quotes.is_trading_day(year, month, day) then
        local close_min = Quotes.close_minute(year, month, day)
        if minute > close_min then
            return chicago_civil_ts(year, month, day, math.floor(close_min / 60), close_min % 60, 0)
        end
    end
    for _ = 1, 10 do
        local noon = chicago_civil_ts(year, month, day, 12, 0, 0)
        if not noon then
            return nil
        end
        local prev = Zones.snapshot(noon - 86400, "America/Chicago")
        if not prev.readable then
            return nil
        end
        year, month, day = prev.year, prev.month, prev.day
        if Quotes.is_trading_day(year, month, day) then
            local close_min = Quotes.close_minute(year, month, day)
            return chicago_civil_ts(year, month, day, math.floor(close_min / 60), close_min % 60, 0)
        end
    end
    return nil
end

-- Off-hours: fetch once if there is no cache from after the last session close.
function Quotes.closed_fetch_needed(now_ts, cache_ts)
    if Quotes.in_session(now_ts) then
        return false
    end
    local close = Quotes.last_session_close(now_ts)
    if not close then
        return type(cache_ts) ~= "number"
    end
    if type(cache_ts) ~= "number" then
        return true
    end
    return cache_ts <= close
end

function Quotes.should_fetch(now_ts, last_ts, force)
    if Quotes.in_session(now_ts) then
        if force then
            return true
        end
        return Quotes.due(now_ts, last_ts, true)
    end
    return Quotes.closed_fetch_needed(now_ts, last_ts)
end

function Quotes.has_quote_data(rows)
    if type(rows) ~= "table" then
        return false
    end
    for _, row in ipairs(rows) do
        if type(row) == "table" and type(row.text) == "string" and row.text ~= "" and row.text ~= "No data" then
            return true
        end
    end
    return false
end

function Quotes.make_cache(rows, fetched_at, provider, note)
    local saved = {}
    for index, row in ipairs(rows or {}) do
        saved[index] = {
            symbol = row.symbol,
            text = row.text,
            feed = row.feed,
            timestamp = row.timestamp,
        }
    end
    return {
        fetched_at = fetched_at,
        provider = provider,
        note = note,
        rows = saved,
    }
end

function Quotes.rows_from_cache(cache, symbols, zone_id, hour12)
    local rows = {}
    if type(cache) ~= "table" or type(cache.rows) ~= "table" then
        return rows
    end
    local by_symbol = {}
    for _, item in ipairs(cache.rows) do
        if type(item) == "table" and type(item.symbol) == "string" then
            by_symbol[item.symbol] = item
        end
    end
    for index, symbol in ipairs(symbols or {}) do
        local item = by_symbol[symbol]
        if item then
            rows[index] = {
                symbol = symbol,
                text = type(item.text) == "string" and item.text or "No data",
                feed = item.feed,
                timestamp = item.timestamp,
                stamp = Quotes.short_stamp(item.timestamp, zone_id, hour12) or item.stamp,
            }
        else
            rows[index] = { symbol = symbol, text = "No data" }
        end
    end
    return rows
end

function Quotes.session_note(base_note, now_ts)
    local note = type(base_note) == "string" and base_note or ""
    note = note:gsub("%s*·%s*Closed", ""):gsub("^Closed$", ""):gsub("%s+$", "")
    if Quotes.in_session(now_ts) then
        if note == "" then
            return nil
        end
        return note
    end
    if note == "" then
        return "Closed"
    end
    return note .. " · Closed"
end

return Quotes
