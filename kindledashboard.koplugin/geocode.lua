-- City lookup via Open-Meteo geocoding. It does not provide the forecast.
-- Several matches are returned so the person can pick the right one.

local Json = require("jsonmini")

local Geocode = {}

local function encode(text)
    return (text:gsub("[^%w%-_%.~]", function(char)
        return string.format("%%%02X", char:byte())
    end))
end

function Geocode.url(name)
    return "https://geocoding-api.open-meteo.com/v1/search?name=" .. encode(name) .. "&count=5&language=en&format=json"
end

function Geocode.parse(body)
    local data = Json.decode(body)
    local rows = data and data.results
    if type(rows) ~= "table" then
        return {}
    end
    local found = {}
    for _, row in ipairs(rows) do
        if type(row.latitude) == "number" and type(row.longitude) == "number" and type(row.name) == "string" then
            local place = row.name
            if type(row.admin1) == "string" and row.admin1 ~= "" then
                place = place .. ", " .. row.admin1
            end
            if type(row.country) == "string" and row.country ~= "" then
                place = place .. ", " .. row.country
            end
            found[#found + 1] = {
                label = place,
                name = row.name,
                latitude = row.latitude,
                longitude = row.longitude,
                timezone = row.timezone,
            }
        end
    end
    return found
end

return Geocode
