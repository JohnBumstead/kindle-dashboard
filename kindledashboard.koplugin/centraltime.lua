-- Chicago helpers kept for older call sites. Conversion lives in zones.lua
-- and does not change the process timezone.

local Zones = require("zones")

local CentralTime = {
    TRUST_YEAR_MIN = 2026,
    TRUST_YEAR_MAX = 2037,
    DST_RULES = "us-2007",
}

local WEEKDAYS = {
    "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday",
}

local MONTHS = {
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
}

local MONTH_DAYS = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }

-- Sakamoto's weekday. 0 = Sunday. Gregorian, no timezone.
local SAKAMOTO = { 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 }

local function weekday_index(year, month, day)
    local y = year
    if month < 3 then
        y = y - 1
    end
    local w = y + math.floor(y / 4) - math.floor(y / 100) + math.floor(y / 400)
    w = w + SAKAMOTO[month] + day
    return w % 7
end

local function is_leap(year)
    if year % 400 == 0 then
        return true
    end
    if year % 100 == 0 then
        return false
    end
    return year % 4 == 0
end

local function month_days(year, month)
    if month == 2 and is_leap(year) then
        return 29
    end
    return MONTH_DAYS[month]
end

local function nth_sunday(year, month, n)
    local first_weekday = weekday_index(year, month, 1)
    local day = 1 + ((7 - first_weekday) % 7)
    return day + (n - 1) * 7
end

local function cmp_civil(a, b)
    for i = 1, 6 do
        if a[i] ~= b[i] then
            if a[i] < b[i] then
                return -1
            end
            return 1
        end
    end
    return 0
end

function CentralTime.is_dst_utc(year, month, day, hour, min, sec)
    local current = { year, month, day, hour, min, sec }
    local start_at = { year, 3, nth_sunday(year, 3, 2), 8, 0, 0 }
    local end_at = { year, 11, nth_sunday(year, 11, 1), 7, 0, 0 }
    return cmp_civil(current, start_at) >= 0 and cmp_civil(current, end_at) < 0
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

function CentralTime.format_12(hour, min)
    local suffix = "AM"
    local h = hour
    if h >= 12 then
        suffix = "PM"
    end
    h = h % 12
    if h == 0 then
        h = 12
    end
    return string.format("%d:%02d %s", h, min, suffix)
end

function CentralTime.format_24(hour, min)
    return string.format("%02d:%02d", hour, min)
end

function CentralTime.offset_label(offset_hours)
    if offset_hours < 0 then
        return string.format("UTC-%d", -offset_hours)
    end
    return string.format("UTC+%d", offset_hours)
end

function CentralTime.assess_year(year)
    if type(year) ~= "number" then
        return { trusted = false, reason = "unreadable", year = nil }
    end
    if year < CentralTime.TRUST_YEAR_MIN then
        return { trusted = false, reason = "before_2026", year = year }
    end
    if year > CentralTime.TRUST_YEAR_MAX then
        return { trusted = false, reason = "after_2037", year = year }
    end
    return { trusted = true, reason = "ok", year = year }
end

function CentralTime.from_utc(year, month, day, hour, min, sec)
    local zoned = Zones.from_utc_civil("America/Chicago", year, month, day, hour, min, sec)
    zoned.dst_rules = CentralTime.DST_RULES
    return zoned
end

function CentralTime.utc_timestamp(year, month, day, hour, min, sec)
    local y = year
    if month <= 2 then
        y = y - 1
    end
    local era = math.floor(y / 400)
    local yoe = y - era * 400
    local moy = month + (month > 2 and -3 or 9)
    local doy = math.floor((153 * moy + 2) / 5) + day - 1
    local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
    local days = era * 146097 + doe - 719468
    return days * 86400 + hour * 3600 + min * 60 + sec
end

function CentralTime.delay_until_next_minute_from_second(sec)
    sec = tonumber(sec) or 0
    sec = sec % 60
    if sec < 0 then
        sec = sec + 60
    end
    local delay = 60 - sec
    if delay < 1 then
        delay = 60
    end
    return delay
end

function CentralTime.delay_until_next_minute(timestamp)
    if type(timestamp) ~= "number" then
        return 60
    end
    local sec = os.date("!%S", timestamp)
    if not sec then
        return 60
    end
    return CentralTime.delay_until_next_minute_from_second(sec)
end

local function unreadable()
    return {
        readable = false,
        timestamp = nil,
        trust = { trusted = false, reason = "unreadable", year = nil },
        time_12 = "--:--",
        time_24 = "--:--",
        date_line = "",
        zone_line = "",
        minute_key = "unreadable",
        device_utc = nil,
        device_local = nil,
        abbr = nil,
        offset_hours = nil,
        offset_label = nil,
        dst_rules = CentralTime.DST_RULES,
    }
end

function CentralTime.snapshot(timestamp)
    if type(timestamp) ~= "number" then
        return unreadable()
    end
    local utc = os.date("!*t", timestamp)
    if type(utc) ~= "table" or type(utc.year) ~= "number" then
        return unreadable()
    end
    local civil = CentralTime.from_utc(utc.year, utc.month, utc.day, utc.hour, utc.min, utc.sec)
    civil.minute_key = string.format("%04d%02d%02d%02d%02d", civil.year, civil.month, civil.day, civil.hour, civil.min)
    civil.readable = true
    civil.timestamp = timestamp
    civil.trust = CentralTime.assess_year(utc.year)
    civil.device_utc = string.format("%04d-%02d-%02d %02d:%02d", utc.year, utc.month, utc.day, utc.hour, utc.min)
    local local_time = os.date("*t", timestamp)
    if type(local_time) == "table" then
        civil.device_local = string.format(
            "%04d-%02d-%02d %02d:%02d",
            local_time.year, local_time.month, local_time.day, local_time.hour, local_time.min
        )
    else
        civil.device_local = nil
    end
    return civil
end

return CentralTime
