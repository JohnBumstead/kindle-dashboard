-- Display timezones with recurring daylight-saving rules.
-- Offsets are hours added to UTC to get local time (Chicago standard is -6).
-- Nothing in this file reads or writes the process timezone.
-- Southern-hemisphere zones whose daylight period crosses New Year are not included.

local Zones = {}

local WEEKDAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
local MONTHS = {
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
}
local MONTH_DAYS = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
local SAKAMOTO = { 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 }

local function is_leap(year)
    if year % 400 == 0 then return true end
    if year % 100 == 0 then return false end
    return year % 4 == 0
end

local function month_days(year, month)
    if month == 2 and is_leap(year) then return 29 end
    return MONTH_DAYS[month]
end

local function weekday_index(year, month, day)
    local y = year
    if month < 3 then y = y - 1 end
    local w = y + math.floor(y / 4) - math.floor(y / 100) + math.floor(y / 400)
    w = w + SAKAMOTO[month] + day
    return w % 7
end

local function nth_wday(year, month, wday, n)
    if n > 0 then
        local first = weekday_index(year, month, 1)
        return 1 + (wday - first) % 7 + (n - 1) * 7
    end
    local last = month_days(year, month)
    local last_w = weekday_index(year, month, last)
    return last - (last_w - wday) % 7
end

function Zones.utc_timestamp(year, month, day, hour, min, sec)
    local y = year
    if month <= 2 then y = y - 1 end
    local era = math.floor(y / 400)
    local yoe = y - era * 400
    local moy = month + (month > 2 and -3 or 9)
    local doy = math.floor((153 * moy + 2) / 5) + day - 1
    local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
    local days = era * 146097 + doe - 719468
    return days * 86400 + hour * 3600 + min * 60 + sec
end

local function add_hours(year, month, day, hour, min, sec, delta)
    hour = hour + delta
    while hour < 0 do
        hour = hour + 24
        day = day - 1
        if day < 1 then
            month = month - 1
            if month < 1 then
                month = 12
                year = year - 1
            end
            day = month_days(year, month)
        end
    end
    while hour >= 24 do
        hour = hour - 24
        day = day + 1
        if day > month_days(year, month) then
            day = 1
            month = month + 1
            if month > 12 then
                month = 1
                year = year + 1
            end
        end
    end
    return year, month, day, hour, min, sec
end

local EUROPE_STOP = { month = 10, nth = -1, wday = 0, hour = 2, at = "dst" }

Zones.list = {
    { id = "UTC", label = "UTC", std_name = "UTC", std_offset = 0 },
    { id = "America/New_York", label = "Eastern", std_name = "EST", std_offset = -5, dst_name = "EDT", dst_offset = -4,
        start = { month = 3, nth = 2, wday = 0, hour = 2, at = "std" },
        stop = { month = 11, nth = 1, wday = 0, hour = 2, at = "dst" } },
    { id = "America/Chicago", label = "Central", std_name = "CST", std_offset = -6, dst_name = "CDT", dst_offset = -5,
        start = { month = 3, nth = 2, wday = 0, hour = 2, at = "std" },
        stop = { month = 11, nth = 1, wday = 0, hour = 2, at = "dst" } },
    { id = "America/Denver", label = "Mountain", std_name = "MST", std_offset = -7, dst_name = "MDT", dst_offset = -6,
        start = { month = 3, nth = 2, wday = 0, hour = 2, at = "std" },
        stop = { month = 11, nth = 1, wday = 0, hour = 2, at = "dst" } },
    { id = "America/Phoenix", label = "Arizona", std_name = "MST", std_offset = -7 },
    { id = "America/Los_Angeles", label = "Pacific", std_name = "PST", std_offset = -8, dst_name = "PDT", dst_offset = -7,
        start = { month = 3, nth = 2, wday = 0, hour = 2, at = "std" },
        stop = { month = 11, nth = 1, wday = 0, hour = 2, at = "dst" } },
    { id = "America/Anchorage", label = "Alaska", std_name = "AKST", std_offset = -9, dst_name = "AKDT", dst_offset = -8,
        start = { month = 3, nth = 2, wday = 0, hour = 2, at = "std" },
        stop = { month = 11, nth = 1, wday = 0, hour = 2, at = "dst" } },
    { id = "Pacific/Honolulu", label = "Hawaii", std_name = "HST", std_offset = -10 },
    { id = "America/Puerto_Rico", label = "Atlantic", std_name = "AST", std_offset = -4 },
    { id = "Europe/London", label = "London", std_name = "GMT", std_offset = 0, dst_name = "BST", dst_offset = 1,
        start = { month = 3, nth = -1, wday = 0, hour = 1, at = "std" },
        stop = EUROPE_STOP },
    { id = "Europe/Paris", label = "Central Europe", std_name = "CET", std_offset = 1, dst_name = "CEST", dst_offset = 2,
        start = { month = 3, nth = -1, wday = 0, hour = 2, at = "std" },
        stop = { month = 10, nth = -1, wday = 0, hour = 3, at = "dst" } },
    { id = "Asia/Tokyo", label = "Japan", std_name = "JST", std_offset = 9 },
}

local by_id = {}
for _, zone in ipairs(Zones.list) do
    by_id[zone.id] = zone
end

function Zones.get(id)
    return by_id[id]
end

function Zones.ids()
    local ids = {}
    for _, zone in ipairs(Zones.list) do
        ids[#ids + 1] = zone.id
    end
    return ids
end

local function rule_utc(zone, year, rule)
    local offset = rule.at == "dst" and zone.dst_offset or zone.std_offset
    local day = nth_wday(year, rule.month, rule.wday, rule.nth)
    local uy, um, ud, uh, umin, us = add_hours(year, rule.month, day, rule.hour, 0, 0, -offset)
    return Zones.utc_timestamp(uy, um, ud, uh, umin, us)
end

local function state_at(zone, utc_ts)
    if not zone.dst_offset then
        return zone.std_offset, zone.std_name
    end
    local probe = os.date("!*t", utc_ts)
    local year = probe and probe.year or 2026
    local events = {}
    for y = year - 1, year + 1 do
        events[#events + 1] = { ts = rule_utc(zone, y, zone.start), offset = zone.dst_offset, abbr = zone.dst_name, kind = "start" }
        events[#events + 1] = { ts = rule_utc(zone, y, zone.stop), offset = zone.std_offset, abbr = zone.std_name, kind = "end" }
    end
    table.sort(events, function(a, b) return a.ts < b.ts end)
    local offset = events[1].kind == "end" and zone.dst_offset or zone.std_offset
    local abbr = offset == zone.dst_offset and zone.dst_name or zone.std_name
    for _, event in ipairs(events) do
        if event.ts <= utc_ts then
            offset = event.offset
            abbr = event.abbr
        end
    end
    return offset, abbr
end

function Zones.offset_label(offset_hours)
    if offset_hours < 0 then
        return string.format("UTC-%d", -offset_hours)
    end
    if offset_hours > 0 then
        return string.format("UTC+%d", offset_hours)
    end
    return "UTC"
end

function Zones.format_12(hour, min)
    local suffix = hour >= 12 and "PM" or "AM"
    local h = hour % 12
    if h == 0 then h = 12 end
    return string.format("%d:%02d %s", h, min, suffix)
end

function Zones.format_24(hour, min)
    return string.format("%02d:%02d", hour, min)
end

function Zones.hour_tick(hour, hour12)
    if not hour12 then
        return string.format("%02d", hour)
    end
    local suffix = hour >= 12 and "p" or "a"
    local h = hour % 12
    if h == 0 then h = 12 end
    return string.format("%d%s", h, suffix)
end

local function civil_from_utc_ts(zone, utc_ts)
    local offset = state_at(zone, utc_ts)
    local utc = os.date("!*t", utc_ts)
    local y, m, d, H, M, S = add_hours(utc.year, utc.month, utc.day, utc.hour, utc.min, utc.sec, offset)
    local _, abbr = state_at(zone, utc_ts)
    return {
        year = y, month = m, day = d, hour = H, min = M, sec = S,
        abbr = abbr, offset_hours = offset,
        weekday = WEEKDAYS[weekday_index(y, m, d) + 1],
        month_name = MONTHS[m],
    }
end

function Zones.from_utc_civil(id, year, month, day, hour, min, sec)
    local zone = Zones.get(id) or Zones.get("UTC")
    local ts = Zones.utc_timestamp(year, month, day, hour, min, sec)
    local local_time = civil_from_utc_ts(zone, ts)
    local_time.time_12 = Zones.format_12(local_time.hour, local_time.min)
    local_time.time_24 = Zones.format_24(local_time.hour, local_time.min)
    local_time.date_line = string.format("%s, %s %d, %d", local_time.weekday, local_time.month_name, local_time.day, local_time.year)
    local_time.offset_label = Zones.offset_label(local_time.offset_hours)
    local_time.zone_line = string.format("%s  %s  %s", zone.label, local_time.abbr, local_time.offset_label)
    local_time.zone_id = zone.id
    local_time.dst_rules = zone.dst_offset and "recurring-iana" or "fixed-offset"
    return local_time
end

function Zones.local_to_utc(id, year, month, day, hour, min, sec)
    local zone = Zones.get(id)
    if not zone then
        return { kind = "unknown_zone" }
    end
    local offsets = { zone.std_offset }
    if zone.dst_offset and zone.dst_offset ~= zone.std_offset then
        offsets[2] = zone.dst_offset
    end
    local found = {}
    local seen = {}
    for _, offset in ipairs(offsets) do
        local uy, um, ud, uh, umin, us = add_hours(year, month, day, hour, min, sec, -offset)
        local ts = Zones.utc_timestamp(uy, um, ud, uh, umin, us)
        local got, abbr = state_at(zone, ts)
        if got == offset and not seen[ts] then
            seen[ts] = true
            found[#found + 1] = { ts = ts, abbr = abbr, offset = offset }
        end
    end
    if #found == 0 then
        return { kind = "gap" }
    end
    if #found > 1 then
        return { kind = "ambiguous", options = found }
    end
    return { kind = "ok", ts = found[1].ts, abbr = found[1].abbr, offset = found[1].offset }
end

function Zones.TRUST_YEAR_MIN() return 2026 end
function Zones.TRUST_YEAR_MAX() return 2037 end

function Zones.assess_year(year)
    if type(year) ~= "number" then
        return { trusted = false, reason = "unreadable", year = nil }
    end
    if year < 2026 then
        return { trusted = false, reason = "before_2026", year = year }
    end
    if year > 2037 then
        return { trusted = false, reason = "after_2037", year = year }
    end
    return { trusted = true, reason = "ok", year = year }
end

function Zones.snapshot(timestamp, zone_id)
    local zone = Zones.get(zone_id) or Zones.get("America/Chicago")
    if type(timestamp) ~= "number" then
        return { readable = false, time_12 = "--:--", time_24 = "--:--", date_line = "", zone_line = "", minute_key = "unreadable", trust = Zones.assess_year(nil) }
    end
    local utc = os.date("!*t", timestamp)
    if type(utc) ~= "table" then
        return { readable = false, time_12 = "--:--", time_24 = "--:--", date_line = "", trust = Zones.assess_year(nil), timestamp = timestamp }
    end
    local civil = Zones.from_utc_civil(zone.id, utc.year, utc.month, utc.day, utc.hour, utc.min, utc.sec)
    civil.readable = true
    civil.timestamp = timestamp
    civil.trust = Zones.assess_year(utc.year)
    civil.minute_key = string.format("%04d%02d%02d%02d%02d", civil.year, civil.month, civil.day, civil.hour, civil.min)
    civil.device_utc = string.format("%04d-%02d-%02d %02d:%02d", utc.year, utc.month, utc.day, utc.hour, utc.min)
    local device_local = os.date("*t", timestamp)
    if type(device_local) == "table" then
        civil.device_local = string.format("%04d-%02d-%02d %02d:%02d", device_local.year, device_local.month, device_local.day, device_local.hour, device_local.min)
    end
    return civil
end

return Zones
