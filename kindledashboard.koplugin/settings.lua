-- Saved board preferences. The sample place is a public city center, not a home address.
-- The file is plain Lua: koreader/settings/kindledashboard.lua

local Placeholders = require("placeholders")

local Settings = {}

Settings.MAX_SYMBOLS = 8
Settings.SYMBOL_LENGTH = 24

Settings.defaults = {
    location_name = "Minneapolis",
    latitude = 44.9778,
    longitude = -93.2650,
    timezone = "America/Chicago",
    units = "F",
    hour12 = true,
    light_on_open = "off",
    open_on_start = false,
    light_seconds = 60,
    weather_minutes = 15,
    quote_provider = "none",
    finnhub_token = "",
    alpaca_key = "",
    alpaca_secret = "",
}

function Settings.default_symbols()
    local list = {}
    for _, stock in ipairs(Placeholders.stocks) do
        list[#list + 1] = stock.symbol or stock.name
    end
    return list
end

function Settings.clean_symbol(text)
    if type(text) ~= "string" then
        return nil
    end
    local trimmed = text:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
    if trimmed == "" or #trimmed > Settings.SYMBOL_LENGTH then
        return nil
    end
    if trimmed:find("[^%w%&%.%/%- ]") then
        return nil
    end
    return trimmed
end

function Settings.normalize(raw)
    local base = {}
    for key, value in pairs(Settings.defaults) do
        base[key] = value
    end
    base.symbols = Settings.default_symbols()
    if type(raw) ~= "table" then
        return base
    end
    if type(raw.location_name) == "string" and raw.location_name ~= "" then
        base.location_name = raw.location_name
    end
    local lat = tonumber(raw.latitude)
    local lon = tonumber(raw.longitude)
    if lat and lon and lat >= -90 and lat <= 90 and lon >= -180 and lon <= 180 then
        base.latitude = lat
        base.longitude = lon
    end
    if type(raw.timezone) == "string" and raw.timezone ~= "" then
        base.timezone = raw.timezone
    end
    if raw.units == "C" or raw.units == "F" then
        base.units = raw.units
    end
    if raw.hour12 == true or raw.hour12 == false then
        base.hour12 = raw.hour12
    end
    if raw.light_on_open == "off" or raw.light_on_open == "keep" then
        base.light_on_open = raw.light_on_open
    end
    if raw.open_on_start == true or raw.open_on_start == false then
        base.open_on_start = raw.open_on_start
    end
    local light_seconds = tonumber(raw.light_seconds)
    if light_seconds == 30 or light_seconds == 60 or light_seconds == 120 then
        base.light_seconds = light_seconds
    end
    local minutes = tonumber(raw.weather_minutes)
    if minutes == 10 or minutes == 15 or minutes == 30 or minutes == 60 then
        base.weather_minutes = minutes
    end
    if raw.quote_provider == "none" or raw.quote_provider == "finnhub" or raw.quote_provider == "alpaca" then
        base.quote_provider = raw.quote_provider
    end
    local function secret(value)
        if type(value) ~= "string" then
            return ""
        end
        value = value:gsub("^%s+", ""):gsub("%s+$", "")
        if value == "" or #value > 200 or value:find("[\r\n]") then
            return ""
        end
        return value
    end
    base.finnhub_token = secret(raw.finnhub_token)
    base.alpaca_key = secret(raw.alpaca_key)
    base.alpaca_secret = secret(raw.alpaca_secret)
    if type(raw.symbols) == "table" then
        local list = {}
        local seen = {}
        for _, item in ipairs(raw.symbols) do
            local symbol = Settings.clean_symbol(item)
            if symbol then
                local key = symbol:lower()
                if not seen[key] then
                    seen[key] = true
                    list[#list + 1] = symbol
                end
            end
            if #list >= Settings.MAX_SYMBOLS then
                break
            end
        end
        if #list > 0 then
            base.symbols = list
        end
    end
    if type(raw.weather_cache) == "table" then
        base.weather_cache = raw.weather_cache
    end
    if type(raw.quote_cache) == "table" then
        base.quote_cache = Settings.clean_quote_cache(raw.quote_cache)
    end
    return base
end

function Settings.clean_quote_cache(raw)
    if type(raw) ~= "table" then
        return nil
    end
    local rows = {}
    if type(raw.rows) == "table" then
        for _, item in ipairs(raw.rows) do
            if type(item) == "table" and type(item.symbol) == "string" and item.symbol ~= "" then
                local row = { symbol = item.symbol }
                if type(item.text) == "string" then
                    row.text = item.text
                end
                if type(item.feed) == "string" then
                    row.feed = item.feed
                end
                if type(item.stamp) == "string" then
                    row.stamp = item.stamp
                end
                if type(item.timestamp) == "number" then
                    row.timestamp = item.timestamp
                end
                rows[#rows + 1] = row
            end
        end
    end
    local cache = { rows = rows }
    if type(raw.fetched_at) == "number" then
        cache.fetched_at = raw.fetched_at
    end
    if type(raw.provider) == "string" then
        cache.provider = raw.provider
    end
    if type(raw.note) == "string" then
        cache.note = raw.note
    end
    return cache
end

function Settings.adopt_file(new_path, old_path)
    local function open_text(path)
        local handle = io.open(path, "r")
        if not handle then
            return nil
        end
        local body = handle:read("*a")
        handle:close()
        return body
    end
    if open_text(new_path) ~= nil or open_text(old_path) == nil then
        return false
    end
    local body = open_text(old_path)
    local dest = io.open(new_path, "w")
    if not dest then
        return false
    end
    dest:write(body)
    dest:close()
    return open_text(new_path) == body
end

function Settings.load(text)
    if type(text) ~= "string" or text == "" then
        return Settings.normalize(nil)
    end
    local source = text
    if not source:match("^%s*return%s") then
        source = "return " .. source
    end
    local chunk, err = loadstring(source)
    if not chunk then
        return Settings.normalize(nil), err
    end
    local ok, value = pcall(chunk)
    if not ok then
        return Settings.normalize(nil), value
    end
    return Settings.normalize(value)
end

local function sequence_length(value)
    local count = 0
    for key in pairs(value) do
        if type(key) ~= "number" or key < 1 or key ~= math.floor(key) then
            return nil
        end
        if key > count then
            count = key
        end
    end
    for index = 1, count do
        if value[index] == nil then
            return nil
        end
    end
    return count
end

local function serialize(value, indent)
    local pad = string.rep(" ", indent)
    if type(value) ~= "table" then
        if type(value) == "string" then
            return string.format("%q", value)
        end
        return tostring(value)
    end
    local count = sequence_length(value)
    if count then
        local parts = { "{\n" }
        for index = 1, count do
            parts[#parts + 1] = pad .. "  " .. serialize(value[index], indent + 2) .. ",\n"
        end
        parts[#parts + 1] = string.rep(" ", math.max(0, indent - 2)) .. "}"
        if indent == 0 then
            parts[#parts] = "}"
        end
        return table.concat(parts)
    end
    local keys = {}
    for key, item in pairs(value) do
        if type(item) ~= "function" then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys, function(left, right)
        return tostring(left) < tostring(right)
    end)
    local parts = { "{\n" }
    for _, key in ipairs(keys) do
        local rendered = serialize(value[key], indent + 2)
        parts[#parts + 1] = pad .. "  " .. string.format("[%q]", tostring(key)) .. " = " .. rendered .. ",\n"
    end
    parts[#parts + 1] = string.rep(" ", math.max(0, indent - 2)) .. "}"
    if indent == 0 then
        parts[#parts] = "}"
    end
    return table.concat(parts)
end

function Settings.dump(settings)
    return "return " .. serialize(settings, 0) .. "\n"
end

return Settings
