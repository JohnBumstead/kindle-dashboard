-- Alpaca latest trades, IEX feed only.
-- https://docs.alpaca.markets/us/reference/stocklatesttrades-1
-- Basic (free) covers US stocks and ETFs from IEX. Latest SIP is a paid plan.
-- This module always sends feed=iex and never requests an index.

local Json = require("jsonmini")
local Zones = require("zones")

local Alpaca = {}

local function encode(text)
    return (text:gsub("[^%w%-_%.~]", function(char)
        return string.format("%%%02X", char:byte())
    end))
end

function Alpaca.snapshots_url(symbols)
    local parts = {}
    for _, symbol in ipairs(symbols or {}) do
        parts[#parts + 1] = encode(symbol)
    end
    return "https://data.alpaca.markets/v2/stocks/snapshots?feed=iex&symbols=" .. table.concat(parts, ",")
end

function Alpaca.trades_url(symbols)
    local parts = {}
    for _, symbol in ipairs(symbols or {}) do
        parts[#parts + 1] = encode(symbol)
    end
    return "https://data.alpaca.markets/v2/stocks/trades/latest?feed=iex&symbols=" .. table.concat(parts, ",")
end

function Alpaca.headers(key, secret)
    return {
        ["APCA-API-KEY-ID"] = key or "",
        ["APCA-API-SECRET-KEY"] = secret or "",
    }
end

function Alpaca.parse_time(text)
    if type(text) ~= "string" then
        return nil
    end
    local year, month, day, hour, min, sec = text:match("^(%d+)%-(%d+)%-(%d+)T(%d+):(%d+):(%d+)")
    if not year then
        return nil
    end
    return Zones.utc_timestamp(tonumber(year), tonumber(month), tonumber(day), tonumber(hour), tonumber(min), tonumber(sec))
end

function Alpaca.parse_trades(body)
    local data = Json.decode(body)
    local trades = data and data.trades
    if type(trades) ~= "table" then
        return nil
    end
    local out = {}
    for symbol, trade in pairs(trades) do
        if type(symbol) == "string" and type(trade) == "table" and type(trade.p) == "number" and trade.p > 0 then
            local feed
            if trade.x == "V" or trade.x == nil then
                feed = "IEX"
            elseif type(trade.x) == "string" and trade.x ~= "" then
                feed = trade.x
            end
            out[symbol:upper()] = {
                text = string.format("%.2f", trade.p),
                timestamp = Alpaca.parse_time(trade.t),
                feed = feed,
            }
        end
    end
    return out
end

function Alpaca.parse_snapshots(body)
    local data = Json.decode(body)
    if type(data) ~= "table" then
        return nil
    end
    local snapshots = data.snapshots or data
    if type(snapshots) ~= "table" then
        return nil
    end
    local out = {}
    for symbol, snap in pairs(snapshots) do
        if type(symbol) == "string" and type(snap) == "table" and symbol ~= "snapshots" then
            local trade = snap.latestTrade
            local prev = snap.prevDailyBar
            if type(trade) == "table" and type(trade.p) == "number" and trade.p > 0 then
                local feed
                if trade.x == "V" or trade.x == nil then
                    feed = "IEX"
                elseif type(trade.x) == "string" and trade.x ~= "" then
                    feed = trade.x
                end
                local change
                if type(prev) == "table" and type(prev.c) == "number" and prev.c ~= 0 then
                    change = string.format("%+.2f%%", (trade.p - prev.c) / prev.c * 100)
                end
                out[symbol:upper()] = {
                    price = string.format("%.2f", trade.p),
                    change = change,
                    timestamp = Alpaca.parse_time(trade.t),
                    feed = feed,
                }
            end
        end
    end
    return out
end

return Alpaca
