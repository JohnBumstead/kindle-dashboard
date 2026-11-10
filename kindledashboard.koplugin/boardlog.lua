-- Bounded text log at koreader/kindledashboard.log.
-- Each append rewrites the tail so the file cannot grow without limit.

local BoardLog = {}

BoardLog.MAX_BYTES = 48 * 1024

function BoardLog.append(path, line)
    if type(path) ~= "string" or path == "" then
        return false
    end
    line = tostring(line or ""):gsub("[\r\n]+", " ")
    if #line > 500 then
        line = line:sub(1, 500)
    end
    local stamp = os.date("!%Y-%m-%dT%H:%M:%SZ") or "--"
    local text = stamp .. " " .. line .. "\n"
    local existing = ""
    local handle = io.open(path, "r")
    if handle then
        existing = handle:read("*a") or ""
        handle:close()
    end
    local combined = existing .. text
    if #combined > BoardLog.MAX_BYTES then
        combined = combined:sub(#combined - BoardLog.MAX_BYTES + 1)
        local cut = combined:find("\n", 1, true)
        if cut then
            combined = combined:sub(cut + 1)
        end
    end
    local out = io.open(path, "w")
    if not out then
        return false
    end
    out:write(combined)
    out:close()
    return true
end

return BoardLog
