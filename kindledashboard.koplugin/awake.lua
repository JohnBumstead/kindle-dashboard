-- Hold idle sleep only while the board is open, then restore the previous state.
-- Kindle: the same runtime powerd flag KOReader's Keep alive plugin uses.
-- All devices: UIManager's in-memory standby counter, when that method exists.
-- Nothing here writes settings, firmware, or a wake alarm.

local Awake = {}

local GET_COMMAND = "lipc-get-prop -i com.lab126.powerd preventScreenSaver"

local function parse_flag(text)
    if type(text) ~= "string" then
        return nil
    end
    return text:match("^%s*([01])%s*$")
end

function Awake.kindle_get_screensaver()
    local handle = io.popen(GET_COMMAND, "r")
    if not handle then
        return nil
    end
    local output = handle:read("*a")
    handle:close()
    return parse_flag(output)
end

function Awake.kindle_set_screensaver(value)
    if value ~= "0" and value ~= "1" then
        return false
    end
    local ok = os.execute("lipc-set-prop -i com.lab126.powerd preventScreenSaver " .. value)
    return ok == 0 or ok == true
end

function Awake.hold(deps)
    deps = deps or {}
    local state = {
        released = false,
        standby = false,
        screensaver = "unchanged",
        _restore = nil,
    }

    if deps.prevent_standby then
        deps.prevent_standby()
        state.standby = true
    end

    if deps.is_kindle and deps.is_kindle() and deps.get_screensaver and deps.set_screensaver then
        local current = deps.get_screensaver()
        if current == "1" then
            state.screensaver = "already"
        elseif current == "0" then
            if deps.set_screensaver("1") then
                state.screensaver = "held"
                state._restore = "0"
            end
        end
    end

    function state:release()
        if self.released then
            return
        end
        self.released = true
        if self._restore and deps.set_screensaver then
            deps.set_screensaver(self._restore)
            self._restore = nil
        end
        if self.standby and deps.allow_standby then
            deps.allow_standby()
            self.standby = false
        end
    end

    return state
end

return Awake
