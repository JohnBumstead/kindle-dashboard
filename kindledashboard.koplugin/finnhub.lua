-- Finnhub /quote. Official docs: https://finnhub.io/docs/api/quote
-- "Get real-time quote data for US stocks." Free plan is 60 calls per minute.
-- The response has no exchange id and no delay flag, so these rows are not
-- labeled IEX or delayed. Index symbols are not requested.

local Json = require("jsonmini")

local Finnhub = {}

local function encode(text)
    return (text:gsub("[^%w%-_%.~]", function(char)
        return string.format("%%%02X", char:byte())
    end))
end

function Finnhub.quote_url(symbol, token)
    return "https://finnhub.io/api/v1/quote?symbol=" .. encode(symbol) .. "&token=" .. encode(token or "")
end

function Finnhub.parse_quote(body)
    local data = Json.decode(body)
    if type(data) ~= "table" then
        return nil
    end
    local price = tonumber(data.c)
    local stamp = tonumber(data.t)
    if not price or price <= 0 or not stamp or stamp <= 0 then
        return nil
    end
    local change_value = tonumber(data.dp)
    local change
    if change_value then
        change = string.format("%+.2f%%", change_value)
    end
    return {
        price = string.format("%.2f", price),
        change = change,
        timestamp = stamp,
    }
end

return Finnhub
