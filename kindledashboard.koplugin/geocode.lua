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

-- True when the reply is readable JSON. A lookup with no matches is still
-- readable: it is an object with no results list.
function Geocode.readable(body)
    return type(Json.decode(body)) == "table"
end

local function clean(text)
    text = text:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    text = text:gsub("^,+", ""):gsub(",+$", "")
    return (text:gsub("^ ", ""):gsub(" $", ""))
end

-- Open-Meteo finds nothing when a country or region follows the city with a
-- space, as in "Galway Ireland". When the text as typed finds nothing, these
-- are tried in order, at most two more lookups:
--   no comma: the same words with a comma before the last word
--             ("Galway, Ireland"), then the words without the last one
--             ("Galway")
--   a comma:  the part before the first comma ("London" for "London, UK")
-- A single word with no comma gets no retry.
function Geocode.retries(name)
    local text = clean(tostring(name or ""))
    local list = {}
    local function add(candidate)
        candidate = clean(candidate)
        if candidate == "" or candidate == text then
            return
        end
        for _, seen in ipairs(list) do
            if seen == candidate then
                return
            end
        end
        list[#list + 1] = candidate
    end
    local comma = text:find(",", 1, true)
    if comma then
        add(text:sub(1, comma - 1))
        return list
    end
    local words = {}
    for word in text:gmatch("%S+") do
        words[#words + 1] = word
    end
    if #words >= 2 then
        local head = table.concat(words, " ", 1, #words - 1)
        add(head .. ", " .. words[#words])
        add(head)
    end
    return list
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
