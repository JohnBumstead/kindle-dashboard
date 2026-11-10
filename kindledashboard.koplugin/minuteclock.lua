-- One awake-only minute timer.
-- The callback is scheduled once, for the next minute boundary. KOReader's
-- UIManager clock is monotonic and does not advance during suspend, and this
-- module never asks the device to wake. Missed minutes are not replayed:
-- the next tick paints the current minute and arms a single following tick.

local CentralTime = require("centraltime")

local MinuteClock = {}
MinuteClock.__index = MinuteClock

function MinuteClock.new(opts)
    local self = setmetatable({
        now = opts.now or os.time,
        snapshot = opts.snapshot,
        schedule = opts.schedule,
        unschedule = opts.unschedule,
        on_minute = opts.on_minute,
        closed = false,
        armed = false,
        last_minute = nil,
        reentries = 0,
    }, MinuteClock)
    self.action = function()
        self:_fire()
    end
    return self
end

function MinuteClock:_snapshot()
    if self.snapshot then
        return self.snapshot()
    end
    return CentralTime.snapshot(self.now())
end

function MinuteClock:_arm(snap)
    if self.closed then
        return
    end
    if self._arming then
        self.reentries = self.reentries + 1
        return
    end
    self._arming = true
    if self.armed then
        self.unschedule(self.action)
        self.armed = false
    end
    -- Anchor to the wall clock at the moment of scheduling. A slow paint
    -- must not reuse the timestamp from before that work, or every tick
    -- lands late by the same amount and the clock falls behind.
    local delay = CentralTime.delay_until_next_minute(self.now())
    if type(delay) ~= "number" or delay < 1 or delay > 60 then
        delay = 60
    end
    self.schedule(delay, self.action)
    self.armed = true
    self._arming = false
end

function MinuteClock:arm(snap)
    if self.closed then
        return
    end
    self.last_minute = snap.minute_key
    self:_arm(snap)
end

function MinuteClock:_fire()
    if self.closed then
        self.armed = false
        return
    end
    if self._arming or self._firing then
        self.reentries = self.reentries + 1
        return
    end
    self._firing = true
    if self.armed then
        self.unschedule(self.action)
    end
    self.armed = false
    local snap = self:_snapshot()
    if snap.minute_key ~= self.last_minute then
        self.last_minute = snap.minute_key
        if self.on_minute then
            self.on_minute(snap)
        end
    end
    self._firing = false
    if not self.closed then
        self:_arm(snap)
    end
end

function MinuteClock:refresh(force)
    if self.closed then
        return
    end
    -- Wall clock at this instant, not the timestamp from the last tick.
    local snap = self:_snapshot()
    local changed = force or snap.minute_key ~= self.last_minute
    self.last_minute = snap.minute_key
    if changed and self.on_minute then
        self.on_minute(snap)
    end
    self:_arm(snap)
end

function MinuteClock:stop()
    self.closed = true
    if self.armed then
        self.unschedule(self.action)
    end
    self.armed = false
end

return MinuteClock
