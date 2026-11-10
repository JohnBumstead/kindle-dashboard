-- Frontlight while the board is open.
-- Uses KOReader's PowerD (Device:getPowerDevice()). No direct sysfs writes.
-- The saved level is the value PowerD already remembered. Turning the light
-- off does not replace that memory, so Close can put the same level back.

local Frontlight = {}

function Frontlight.capture(powerd)
    if not powerd or not powerd.device or not powerd.device.hasFrontlight then
        return nil
    end
    local ok, has = pcall(function()
        return powerd.device:hasFrontlight()
    end)
    if not ok or not has then
        return nil
    end
    if not powerd.isFrontlightOn or not powerd.turnOffFrontlight then
        return nil
    end
    local was_on = false
    local on_ok, on = pcall(function()
        return powerd:isFrontlightOn()
    end)
    if on_ok and on then
        was_on = true
    end
    return {
        powerd = powerd,
        was_on = was_on,
        level = powerd.fl_intensity,
        fl_min = powerd.fl_min or 0,
        fl_max = powerd.fl_max or 24,
        dirty = false,
        restored = false,
    }
end

function Frontlight.level_for_tap(saved)
    if not saved then
        return nil
    end
    local min_level = saved.fl_min or 0
    if type(saved.level) == "number" and saved.level > min_level then
        return saved.level
    end
    local max_level = saved.fl_max or (min_level + 10)
    local fallback = math.floor(min_level + (max_level - min_level) * 0.4)
    if fallback <= min_level then
        fallback = min_level + 1
    end
    return fallback
end

function Frontlight.turn_off(saved)
    if not saved or saved.restored then
        return false
    end
    local powerd = saved.powerd
    local on_ok, on = pcall(function()
        return powerd:isFrontlightOn()
    end)
    if not on_ok or not on then
        return false
    end
    local off_ok = pcall(function()
        powerd:turnOffFrontlight()
    end)
    if off_ok then
        saved.dirty = true
    end
    return off_ok
end

function Frontlight.turn_on_temporary(saved)
    if not saved or saved.restored then
        return false
    end
    local powerd = saved.powerd
    local level = Frontlight.level_for_tap(saved)
    if type(level) ~= "number" then
        return false
    end
    if powerd.fl_intensity ~= level and powerd.setIntensity then
        local set_ok = pcall(function()
            powerd:setIntensity(level)
        end)
        if not set_ok then
            return false
        end
        saved.dirty = true
    end
    local on_ok, on = pcall(function()
        return powerd:isFrontlightOn()
    end)
    if on_ok and on then
        saved.dirty = true
        return true
    end
    if not powerd.turnOnFrontlight then
        return false
    end
    local lit_ok = pcall(function()
        powerd:turnOnFrontlight()
    end)
    if lit_ok then
        saved.dirty = true
    end
    return lit_ok
end

function Frontlight.restore(saved)
    if not saved or not saved.dirty or saved.restored then
        return false
    end
    saved.restored = true
    local powerd = saved.powerd
    if saved.was_on then
        if type(saved.level) == "number" and powerd.fl_intensity ~= saved.level and powerd.setIntensity then
            pcall(function()
                powerd:setIntensity(saved.level)
            end)
        end
        local on_ok, on = pcall(function()
            return powerd:isFrontlightOn()
        end)
        if (not on_ok or not on) and powerd.turnOnFrontlight then
            pcall(function()
                powerd:turnOnFrontlight()
            end)
        end
        return true
    end
    local on_ok, on = pcall(function()
        return powerd:isFrontlightOn()
    end)
    if on_ok and on and powerd.turnOffFrontlight then
        pcall(function()
            powerd:turnOffFrontlight()
        end)
    end
    if type(saved.level) == "number" then
        powerd.fl_intensity = saved.level
    end
    return true
end

return Frontlight
