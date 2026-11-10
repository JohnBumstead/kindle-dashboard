-- Propose a device clock change from a wall time in the selected zone.
-- Opening this module does not change the clock.

local Zones = require("zones")

local ClockSet = {}

function ClockSet.propose(zone_id, year, month, day, hour, min, choice_ts)
    local result = Zones.local_to_utc(zone_id, year, month, day, hour, min, 0)
    if result.kind == "unknown_zone" then
        return { ok = false, message = "That timezone is not in this plugin's list. The clock was not changed." }
    end
    if result.kind == "gap" then
        return {
            ok = false,
            message = "That local time does not exist because clocks spring forward. Pick a time before or after the jump. The clock was not changed.",
        }
    end
    if result.kind == "ambiguous" and not choice_ts then
        local options = {}
        for _, option in ipairs(result.options) do
            local when = Zones.snapshot(option.ts, zone_id)
            options[#options + 1] = {
                ts = option.ts,
                label = when.time_12 .. " " .. option.abbr .. "  (" .. when.device_utc .. " UTC)",
            }
        end
        return { ok = false, ambiguous = true, options = options, message = "That hour happens twice. Choose which one." }
    end
    local ts = result.ts
    if result.kind == "ambiguous" then
        ts = choice_ts
    end
    local when = Zones.snapshot(ts, zone_id)
    return {
        ok = true,
        ts = ts,
        summary = string.format(
            "Set the Kindle clock so %s is %s on %s. UTC will be %s. The Kindle timezone setting is not changed.",
            zone_id, when.time_12, when.date_line, when.device_utc
        ),
    }
end

function ClockSet.apply(proposal, set_datetime, read_time)
    if not proposal or not proposal.ok then
        return { ok = false, message = "Nothing was sent to the clock." }
    end
    if type(set_datetime) ~= "function" then
        return { ok = false, message = "This KOReader build cannot set the device clock. Nothing was changed." }
    end
    local device_local = os.date("*t", proposal.ts)
    if type(device_local) ~= "table" then
        return { ok = false, message = "Could not translate that instant for this device. Nothing was changed." }
    end
    local reported = set_datetime(device_local.year, device_local.month, device_local.day, device_local.hour, device_local.min, device_local.sec or 0)
    if reported ~= true then
        return { ok = false, message = "The device did not report that the clock was set. Nothing was confirmed." }
    end
    local seen = read_time()
    if type(seen) ~= "number" or math.abs(seen - proposal.ts) > 180 then
        return { ok = false, message = "The clock was not confirmed by reading it back. Do not treat the time as updated." }
    end
    return { ok = true, message = "The device clock matches the time you confirmed." }
end

return ClockSet
