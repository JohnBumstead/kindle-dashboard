-- HTTPS GET with certificate verification left on.
-- Prefers an IPv4 address and sends the hostname as SNI, which is what
-- api.weather.gov and most current hosts require. Verification is never turned off.

local Tls = {}

Tls.USER_AGENT = "centralboard (KOReader plugin; public weather display)"

Tls.PROBES = {
    { name = "example.com", url = "https://example.com/" },
    { name = "api.weather.gov", url = "https://api.weather.gov/" },
}

function Tls.classify(message)
    local text = tostring(message or ""):lower()
    if text:find("timeout", 1, true) or text:find("timed out", 1, true) or text:find("wantread", 1, true) or text:find("sink timeout", 1, true) then
        return "timeout"
    end
    if text:find("host not found", 1, true) or text:find("name or service not known", 1, true)
        or text:find("nodename nor servname", 1, true) or text:find("temporary failure in name resolution", 1, true)
        or text:find("no address associated", 1, true) or text:find("name resolution", 1, true) then
        return "dns"
    end
    if text:find("cert", 1, true) or text:find("verify", 1, true) or text:find("handshake", 1, true)
        or text:find("ssl", 1, true) or text:find("tls", 1, true) or text:find("alert", 1, true)
        or text:find("ca bundle", 1, true) or text:find("unknown ca", 1, true) then
        return "tls"
    end
    return "network"
end

function Tls.short(kind, code)
    if kind == "dns" then return "DNS failed" end
    if kind == "timeout" then return "Timed out" end
    if kind == "tls" then return "TLS/certificate error" end
    if kind == "http" or (type(code) == "number" and code ~= 200) then
        return "HTTP " .. tostring(code or "?")
    end
    if kind == "parse" then return "Reply was not usable" end
    if kind == "offline" then return "Wi-Fi not connected" end
    return "Could not reach NWS"
end

function Tls.find_cafile()
    local paths = { "data/ca-bundle.crt" }
    local lfs_ok, lfs = pcall(require, "libs/libkoreader-lfs")
    if lfs_ok and lfs.currentdir then
        paths[#paths + 1] = lfs.currentdir() .. "/data/ca-bundle.crt"
    end
    local data_ok, DataStorage = pcall(require, "datastorage")
    if data_ok and DataStorage.getDataDir then
        local dir_ok, dir = pcall(function() return DataStorage:getDataDir() end)
        if dir_ok and type(dir) == "string" then
            paths[#paths + 1] = dir .. "/data/ca-bundle.crt"
        end
    end
    paths[#paths + 1] = "/etc/ssl/certs/ca-certificates.crt"
    for _, path in ipairs(paths) do
        local handle = io.open(path, "r")
        if handle then
            handle:close()
            return path
        end
    end
    return nil
end

local function split_url(url)
    local host, port, path = url:match("^https://([^/:]+):(%d+)(/.*)$")
    if host then
        return host, tonumber(port), path
    end
    host, path = url:match("^https://([^/:]+)(/.*)$")
    if host then
        return host, 443, path
    end
    host = url:match("^https://([^/:]+)$")
    if host then
        return host, 443, "/"
    end
    return nil
end

local function resolve_ipv4(host)
    local socket = require("socket")
    if socket.dns.getaddrinfo then
        local answers, err = socket.dns.getaddrinfo(host)
        if type(answers) ~= "table" then
            return nil, err or "DNS failed"
        end
        local any
        for _, item in ipairs(answers) do
            if item.addr and not any then
                any = item.addr
            end
            if item.family == "inet" and item.addr then
                return item.addr
            end
        end
        if any then
            return any
        end
        return nil, "DNS failed"
    end
    local ip, err = socket.dns.toip(host)
    if not ip then
        return nil, err or "DNS failed"
    end
    return ip
end

local function read_response(conn)
    local chunks = {}
    local total = 0
    while total < 512 * 1024 do
        local data, err, partial = conn:receive(8192)
        local piece = data or partial
        if piece and #piece > 0 then
            chunks[#chunks + 1] = piece
            total = total + #piece
        end
        if not data then
            if err and err ~= "closed" and err ~= "timeout" and not (partial and #partial > 0) then
                return nil, err
            end
            break
        end
    end
    return table.concat(chunks)
end

local function header_map(block)
    local headers = {}
    for line in (block or ""):gmatch("[^\r\n]+") do
        local key, value = line:match("^([^:]+):%s*(.*)$")
        if key then
            headers[key:lower()] = value
        end
    end
    return headers
end

local function extra_header_block(extra)
    if type(extra) ~= "table" then
        return ""
    end
    local lines = {}
    for key, value in pairs(extra) do
        if type(key) == "string" and type(value) == "string"
            and not key:find("[\r\n]") and not value:find("[\r\n]") then
            lines[#lines + 1] = key .. ": " .. value .. "\r\n"
        end
    end
    table.sort(lines)
    return table.concat(lines)
end

local function once(url, cafile, timeout_seconds, protocol, extra_headers)
    local host, port, path = split_url(url)
    if not host then
        return nil, nil, "network", "Bad URL", nil
    end
    local socket_ok, socket = pcall(require, "socket")
    local ssl_ok, ssl = pcall(require, "ssl")
    if not socket_ok or not ssl_ok then
        return nil, nil, "tls", tostring(ssl or socket), nil
    end
    local ip, dns_err = resolve_ipv4(host)
    if not ip then
        local kind = Tls.classify(dns_err)
        if kind == "network" then kind = "dns" end
        return nil, nil, kind, tostring(dns_err), nil
    end
    local sock = socket.tcp()
    sock:settimeout(timeout_seconds)
    local connected, connect_err = sock:connect(ip, port)
    if not connected then
        sock:close()
        return nil, nil, Tls.classify(connect_err), tostring(connect_err) .. " via " .. ip, nil
    end
    local secured, wrap_err = ssl.wrap(sock, {
        mode = "client",
        protocol = protocol or "any",
        verify = "peer",
        cafile = cafile,
        options = { "all", "no_sslv2", "no_sslv3", "no_tlsv1" },
    })
    if not secured then
        sock:close()
        return nil, nil, "tls", tostring(wrap_err), nil
    end
    secured:settimeout(timeout_seconds)
    if secured.sni then
        secured:sni(host)
    end
    local shook, shake_err = secured:dohandshake()
    if not shook then
        secured:close()
        return nil, nil, "tls", tostring(shake_err), nil
    end
    local request = table.concat({
        "GET ", path, " HTTP/1.0\r\n",
        "Host: ", host, "\r\n",
        "User-Agent: ", Tls.USER_AGENT, "\r\n",
        "Accept: application/geo+json, application/json\r\n",
        extra_header_block(extra_headers),
        "Connection: close\r\n\r\n",
    })
    local sent, send_err = secured:send(request)
    if not sent then
        secured:close()
        return nil, nil, Tls.classify(send_err), tostring(send_err), nil
    end
    local raw, read_err = read_response(secured)
    secured:close()
    if not raw or raw == "" then
        return nil, nil, Tls.classify(read_err or "empty reply"), tostring(read_err or "empty reply"), nil
    end
    local status_text, rest = raw:match("^HTTP/%d%.%d%s+(%d%d%d).-\r\n(.*)$")
    if not status_text then
        return nil, nil, "network", "Not an HTTP response", nil
    end
    local header_block, body = rest:match("^(.-)\r\n\r\n(.*)$")
    if not header_block then
        header_block, body = rest, ""
    end
    return tonumber(status_text), body or "", nil, nil, header_map(header_block)
end

function Tls.get(url, cafile, timeout_seconds, extra_headers)
    if type(cafile) ~= "string" or cafile == "" then
        return nil, nil, "tls", "CA bundle was not found. Certificate checks stay on."
    end
    timeout_seconds = timeout_seconds or 12
    local socketutil
    pcall(function()
        socketutil = require("socketutil")
        if socketutil.set_timeout then
            socketutil:set_timeout(timeout_seconds, timeout_seconds + 5)
        end
    end)
    local function finish(code, body, kind, detail, headers)
        if socketutil and socketutil.reset_timeout then
            socketutil:reset_timeout()
        end
        return code, body, kind, detail, headers
    end
    local hops = 0
    local current = url
    local origin = split_url(url)
    while hops < 3 do
        local send_headers = extra_headers
        local host = split_url(current)
        if hops > 0 and host ~= origin then
            send_headers = nil
        end
        local code, body, kind, detail, headers = once(current, cafile, timeout_seconds, "any", send_headers)
        if kind == "tls" then
            local again_code, again_body, again_kind, again_detail, again_headers = once(current, cafile, timeout_seconds, "tlsv1_2", send_headers)
            if not again_kind then
                code, body, kind, detail, headers = again_code, again_body, again_kind, again_detail, again_headers
            else
                detail = detail or again_detail
            end
        end
        if kind then
            return finish(code, body, kind, detail)
        end
        if code == 301 or code == 302 or code == 303 or code == 307 or code == 308 then
            local location = headers and headers.location
            if type(location) == "string" and location:sub(1, 8) == "https://" then
                current = location
                hops = hops + 1
            else
                return finish(code, body, "http", "HTTP " .. tostring(code))
            end
        else
            if code ~= 200 then
                local snippet = ""
                if type(body) == "string" and body ~= "" then
                    snippet = " " .. body:gsub("%s+", " "):sub(1, 180)
                end
                return finish(code, body, "http", "HTTP " .. tostring(code) .. snippet, headers)
            end
            return finish(code, body, nil, nil, headers)
        end
    end
    return finish(nil, nil, "http", "Too many redirects")
end

return Tls
