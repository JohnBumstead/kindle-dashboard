-- Small JSON reader and writer for the weather payloads.
-- Strings, numbers, objects, arrays, true, false, and null.

local Json = {}

local function skip(text, i)
    local _, j = text:find("^[ \n\r\t]*", i)
    return j + 1
end

local parse_value

local function parse_string(text, i)
    local out = {}
    i = i + 1
    while i <= #text do
        local c = text:sub(i, i)
        if c == '"' then
            return table.concat(out), i + 1
        end
        if c == "\\" then
            local n = text:sub(i + 1, i + 1)
            local map = { ["\""] = "\"", ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
            if map[n] then
                out[#out + 1] = map[n]
                i = i + 2
            elseif n == "u" then
                local hex = text:sub(i + 2, i + 5)
                local code = tonumber(hex, 16) or 63
                if code < 128 then
                    out[#out + 1] = string.char(code)
                elseif code < 2048 then
                    out[#out + 1] = string.char(192 + math.floor(code / 64), 128 + (code % 64))
                else
                    out[#out + 1] = string.char(224 + math.floor(code / 4096), 128 + math.floor((code % 4096) / 64), 128 + (code % 64))
                end
                i = i + 6
            else
                return nil, i
            end
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    return nil, i
end

local function parse_number(text, i)
    local token = text:match("^%-?%d+%.?%d*[eE]?[%+%-]?%d*", i)
    if not token or token == "" or token == "-" then
        return nil, i
    end
    return tonumber(token), i + #token
end

local function parse_array(text, i)
    local arr = {}
    i = skip(text, i + 1)
    if text:sub(i, i) == "]" then
        return arr, i + 1
    end
    while true do
        local value
        value, i = parse_value(text, i)
        if value == nil and text:sub(i, i) ~= "n" then
            if value == nil then
                -- null is stored as a sentinel below; parse_value returns nil, next for null
            end
        end
        arr[#arr + 1] = value
        i = skip(text, i)
        local mark = text:sub(i, i)
        if mark == "]" then
            return arr, i + 1
        end
        if mark ~= "," then
            return nil, i
        end
        i = skip(text, i + 1)
    end
end

local function parse_object(text, i)
    local obj = {}
    i = skip(text, i + 1)
    if text:sub(i, i) == "}" then
        return obj, i + 1
    end
    while true do
        if text:sub(i, i) ~= '"' then
            return nil, i
        end
        local key
        key, i = parse_string(text, i)
        i = skip(text, i)
        if text:sub(i, i) ~= ":" then
            return nil, i
        end
        i = skip(text, i + 1)
        local value
        value, i = parse_value(text, i)
        obj[key] = value
        i = skip(text, i)
        local mark = text:sub(i, i)
        if mark == "}" then
            return obj, i + 1
        end
        if mark ~= "," then
            return nil, i
        end
        i = skip(text, i + 1)
    end
end

parse_value = function(text, i)
    i = skip(text, i)
    local c = text:sub(i, i)
    if c == '"' then
        return parse_string(text, i)
    end
    if c == "{" then
        return parse_object(text, i)
    end
    if c == "[" then
        return parse_array(text, i)
    end
    if c == "t" and text:sub(i, i + 3) == "true" then
        return true, i + 4
    end
    if c == "f" and text:sub(i, i + 4) == "false" then
        return false, i + 5
    end
    if c == "n" and text:sub(i, i + 3) == "null" then
        return nil, i + 4
    end
    if c == "-" or c:match("%d") then
        return parse_number(text, i)
    end
    return nil, i
end

function Json.decode(text)
    if type(text) ~= "string" then
        return nil, "not json"
    end
    local value, next_i = parse_value(text, 1)
    if not next_i then
        return nil, "parse error"
    end
    return value
end

local function encode(value)
    local kind = type(value)
    if kind == "nil" then
        return "null"
    end
    if kind == "boolean" then
        return value and "true" or "false"
    end
    if kind == "number" then
        return string.format("%.10g", value)
    end
    if kind == "string" then
        local out = { '"' }
        for index = 1, #value do
            local ch = value:sub(index, index)
            local byte = value:byte(index)
            if ch == '"' then
                out[#out + 1] = '\\"'
            elseif ch == "\\" then
                out[#out + 1] = "\\\\"
            elseif ch == "\n" then
                out[#out + 1] = "\\n"
            elseif byte < 32 then
                out[#out + 1] = string.format("\\u%04x", byte)
            else
                out[#out + 1] = ch
            end
        end
        out[#out + 1] = '"'
        return table.concat(out)
    end
    if kind ~= "table" then
        return "null"
    end
    local is_array = true
    local n = 0
    for k in pairs(value) do
        if type(k) ~= "number" then
            is_array = false
            break
        end
        if k > n then n = k end
    end
    if is_array then
        local parts = {}
        for i = 1, n do
            parts[i] = encode(value[i])
        end
        return "[" .. table.concat(parts, ",") .. "]"
    end
    local parts = {}
    for k, v in pairs(value) do
        parts[#parts + 1] = encode(tostring(k)) .. ":" .. encode(v)
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

Json.encode = encode

return Json
