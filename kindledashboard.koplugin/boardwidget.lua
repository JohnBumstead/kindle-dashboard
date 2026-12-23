-- Full-screen board. Built from KOReader widgets and painted by UIManager.
-- The page underneath is covered while this widget is modal, and it is restored
-- when the widget closes. No separate framebuffer loop.

local Awake = require("awake")
local BoardLog = require("boardlog")
local Blitbuffer = require("ffi/blitbuffer")
local CentralTime = require("centraltime")
local Device = require("device")
local Font = require("ui/font")
local Frontlight = require("frontlight")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local Layout = require("layout")
local Nws = require("nws")
local Settings = require("settings")
local WeatherView = require("weatherview")
local BatteryIcon = require("batteryicon")
local Zones = require("zones")
local LeftContainer = require("ui/widget/container/leftcontainer")
local LineWidget = require("ui/widget/linewidget")
local MinuteClock = require("minuteclock")
local Placeholders = require("placeholders")
local Quotes = require("quotes")
local RightContainer = require("ui/widget/container/rightcontainer")
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Button = require("ui/widget/button")
local CenterContainer = require("ui/widget/container/centercontainer")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local Widget = require("ui/widget/widget")
local Screen = Device.screen
local _ = require("gettext")

local Band = WidgetContainer:extend{}

function Band:getSize()
    return Geom:new{ w = self.band_w, h = self.band_h }
end

function Band:paintTo(bb, x, y)
    if self[1] then
        self[1]:paintTo(bb, x, y)
    end
end

-- Solid rectangle, used for the T stem so we do not depend on LineWidget
-- being willing to paint a tall, narrow bar.
local BlackBar = Widget:extend{}

function BlackBar:init()
    self.dimen = Geom:new{ w = self.bar_w, h = self.bar_h }
end

function BlackBar:getSize()
    return Geom:new{ w = self.bar_w, h = self.bar_h }
end

function BlackBar:paintTo(bb, x, y)
    if self.bar_w > 0 and self.bar_h > 0 then
        bb:paintRect(x, y, self.bar_w, self.bar_h, Blitbuffer.COLOR_BLACK)
    end
end

local BoardWidget = InputContainer:extend{
    name = "centralboard",
    modal = true,
    covers_fullscreen = true,
    stop_events_propagation = true,
}

local function screen_size(screen)
    local width, height
    if screen and screen.getWidth then
        width = screen:getWidth()
        height = screen:getHeight()
    end
    if type(width) ~= "number" or width < 1 then
        width = 758
    end
    if type(height) ~= "number" or height < 1 then
        height = 1024
    end
    return math.floor(width), math.floor(height)
end

local function dpi_scale(screen)
    if screen and screen.scaleBySize then
        local ok, scaled = pcall(screen.scaleBySize, screen, 100)
        if ok and type(scaled) == "number" and scaled > 0 then
            return scaled / 100
        end
    end
    return 1
end

local function prefer_twelve_hour()
    local settings = rawget(_G, "G_reader_settings")
    if settings and settings.readSetting then
        local ok, value = pcall(function()
            return settings:readSetting("twelve_hour_clock")
        end)
        if ok and value ~= nil then
            return value == true
        end
    end
    return true
end

local function awake_line(mode)
    if mode == "held" then
        return Placeholders.awake_held
    end
    if mode == "already" then
        return Placeholders.awake_already
    end
    return Placeholders.awake_unchanged
end

function BoardWidget:_details_text()
    local snap = self._snap or {}
    local zone = Zones.get(snap.zone_id or (self._settings and self._settings.timezone))
    local lines = { Placeholders.details_intro_for(zone) }
    if snap.device_utc then
        table.insert(lines, "Device UTC  " .. snap.device_utc)
    end
    if snap.device_local then
        table.insert(lines, "Device local  " .. snap.device_local)
    end
    if snap.zone_line and snap.zone_line ~= "" then
        table.insert(lines, snap.zone_line)
    end
    local dst_line = Placeholders.dst_line_for(zone)
    if dst_line then
        table.insert(lines, dst_line)
    end
    table.insert(lines, awake_line(self._awake_mode))
    table.insert(lines, Placeholders.wake_limit)
    table.insert(lines, Placeholders.swipe_hint)
    local health = self:_health_text()
    if health ~= "" then
        table.insert(lines, health)
    end
    return table.concat(lines, "\n")
end

function BoardWidget:_show_details()
    if self._closed then
        return
    end
    if self._details then
        UIManager:close(self._details)
        self._details = nil
    end
    local InfoMessage = require("ui/widget/infomessage")
    self._details = InfoMessage:new{
        text = self:_details_text(),
        show_parent = self,
    }
    UIManager:show(self._details)
end

function BoardWidget:_face(pixels)
    local size = Layout.font_size_for_pixels(pixels, self._scale)
    return Font:getFace("cfont", size)
end

function BoardWidget:_text(text, pixels, role, max_width, bold, fgcolor)
    return TextWidget:new{
        text = _(text),
        role = role,
        face = self:_face(pixels),
        bold = bold and true or false,
        max_width = max_width,
        fgcolor = fgcolor or Blitbuffer.COLOR_BLACK,
        padding = 0,
    }
end

function BoardWidget:_time_text(snap)
    if not snap.readable then
        return "--:--"
    end
    if self._twelve then
        return snap.time_12
    end
    return snap.time_24
end

function BoardWidget:_paint_clock(snap, plan)
    local band = plan.sections[1]
    local width = band.w - plan.pad * 2
    local fonts = plan.clock
    local lines = {}
    if snap.trust and snap.trust.trusted and snap.readable then
        lines = {
            self:_text(self:_time_text(snap), fonts.time, "clock_time", width, true),
            self:_text(snap.date_line, fonts.body, "clock_date", width, false),
        }
    else
        lines = {
            self:_text(Placeholders.warning_title, fonts.warning, "clock_warning", width, true),
        }
        if snap.readable then
            table.insert(lines, self:_text(Placeholders.warning_detail(snap.device_utc), fonts.body, "clock_detail", width, false))
            table.insert(lines, self:_text(self:_time_text(snap), fonts.medium, "clock_time", width, true))
            table.insert(lines, self:_text(snap.date_line or "", fonts.small, "clock_date", width, false))
            table.insert(lines, self:_text(snap.zone_line or "", fonts.small, "clock_zone", width, false))
        else
            table.insert(lines, self:_text(Placeholders.warning_unread, fonts.body, "clock_detail", width, false))
            table.insert(lines, self:_text("--:--", fonts.medium, "clock_time", width, true))
        end
    end

    local group_items = {}
    for index, line in ipairs(lines) do
        table.insert(group_items, line)
        if index < #lines then
            table.insert(group_items, VerticalSpan:new{ width = plan.gap })
        end
    end
    local group = VerticalGroup:new{ align = "center" }
    for index, item in ipairs(group_items) do
        group[index] = item
    end
    return CenterContainer:new{
        dimen = Geom:new{ w = band.w, h = band.h },
        group,
    }
end

function BoardWidget:_ui_text()
    return {
        text = function(_, text, pixels, role, max_width, bold)
            return self:_text(text, pixels, role, max_width, bold)
        end,
    }
end

function BoardWidget:_paint_weather(plan)
    return WeatherView.build(self:_ui_text(), plan, self._weather)
end

function BoardWidget:_stock_cell(text, role, width, height, baseline, bold, align_right, pixels)
    local label = TextWidget:new{
        text = _(text),
        role = role,
        face = self:_face(pixels or self._plan.stocks.body),
        bold = bold and true or false,
        max_width = math.max(20, width - 4),
        padding = 0,
        use_xtext = true,
        forced_height = height,
        forced_baseline = baseline,
        fgcolor = Blitbuffer.COLOR_BLACK,
    }
    local box = align_right and RightContainer or LeftContainer
    return box:new{
        dimen = Geom:new{ w = width, h = height },
        label,
    }
end

function BoardWidget:_stock_row(symbol, quote, index, plan)
    local band = plan.sections[3]
    local inner = band.w - plan.pad * 2
    local name_w = math.floor(inner * 0.58)
    local value_w = inner - name_w
    local text_h = math.min(plan.stocks.row_h, Layout.line_height(plan.stocks.body))
    local baseline = math.max(1, text_h - 4)
    local name_cell
    local proxy = Quotes.proxy(symbol)
    if proxy then
        local name_part = math.floor(name_w * 0.58)
        local via_part = name_w - name_part
        name_cell = HorizontalGroup:new{
            align = "center",
            self:_stock_cell(proxy.name, "stock_name_" .. index, name_part, text_h, baseline, true, false),
            self:_stock_cell(Quotes.via_line(symbol, quote), "stock_via_" .. index, via_part, text_h, baseline, false, false, plan.stocks.small),
        }
    else
        name_cell = self:_stock_cell(Quotes.label(symbol), "stock_name_" .. index, name_w, text_h, baseline, true, false)
    end
    local row = HorizontalGroup:new{
        align = "center",
        HorizontalSpan:new{ width = plan.pad },
        name_cell,
        self:_stock_cell(Quotes.value_line(symbol, quote), "stock_value_" .. index, value_w, text_h, baseline, proxy and true or false, true),
    }
    return CenterContainer:new{
        dimen = Geom:new{ w = band.w, h = plan.stocks.row_h },
        row,
    }
end

function BoardWidget:_paint_stocks(plan)
    local band = plan.sections[3]
    local width = band.w - plan.pad * 2
    local group = VerticalGroup:new{ align = "center" }
    local symbols = self._settings and self._settings.symbols or {}
    local limit = math.min(#symbols, plan.stocks.max_rows or #symbols)
    local items = {
        VerticalSpan:new{ width = plan.gap },
        CenterContainer:new{
            dimen = Geom:new{ w = band.w, h = Layout.line_height(plan.stocks.title) },
            self:_text(Placeholders.stocks_title, plan.stocks.title, "stocks_title", width, true),
        },
        CenterContainer:new{
            dimen = Geom:new{ w = band.w, h = Layout.line_height(plan.stocks.small or plan.stocks.body) },
            self:_text(self._quote_note or Placeholders.stocks_connected, plan.stocks.small or plan.stocks.body, "stocks_connected", width, false),
        },
    }
    for index = 1, limit do
        local quote = (self._quotes or {})[index] or { text = Placeholders.stock_value }
        table.insert(items, self:_stock_row(symbols[index], quote, index, plan))
    end
    for index, item in ipairs(items) do
        group[index] = item
    end
    return FrameContainer:new{
        width = band.w,
        height = band.h,
        bordersize = 0,
        padding = 0,
        margin = 0,
        background = Blitbuffer.COLOR_WHITE,
        group,
    }
end

function BoardWidget:_centered_line(text, pixels, role, width, plan)
    return CenterContainer:new{
        dimen = Geom:new{ w = width, h = Layout.line_height(pixels) },
        self:_text(text, pixels, role, width - plan.pad * 2, false),
    }
end


function BoardWidget:_battery_level(pct)
    if type(pct) ~= "number" then
        return nil
    end
    if pct <= 0 then
        return 0
    end
    if pct > 100 then
        pct = 100
    end
    return math.ceil(pct / 12.5)
end

function BoardWidget:_read_battery()
    local pct
    local charging = false
    local ok = pcall(function()
        local powerd = self:_powerd()
        if not powerd then
            return
        end
        if powerd.getCapacity then
            pct = powerd:getCapacity()
        end
        if powerd.isCharging then
            local value = powerd:isCharging()
            if value == true or value == 1 or value == "1" or value == "true" then
                charging = true
            end
        end
    end)
    if not ok then
        pct = nil
        charging = false
    end
    pct = tonumber(pct)
    if pct then
        pct = math.floor(pct + 0.5)
        if pct < 0 then
            pct = 0
        end
        if pct > 100 then
            pct = 100
        end
    end
    return {
        pct = pct,
        charging = charging,
        level = self:_battery_level(pct),
    }
end

function BoardWidget:_battery_caption(reading)
    if not reading or reading.pct == nil then
        return "?"
    end
    local text = string.format("%d%%", reading.pct)
    if reading.pct < 15 and not reading.charging then
        text = text .. " " .. _(Placeholders.charge)
    end
    return text
end

function BoardWidget:_battery_changed()
    local reading = self:_read_battery()
    local prev = self._battery
    local changed = not prev
        or prev.pct ~= reading.pct
        or prev.charging ~= reading.charging
    self._battery = reading
    return changed
end

function BoardWidget:_paint_close(plan)
    local band = plan.close
    local rule_h = 2
    local stem_w = 2
    local inner_h = math.max(1, band.h - rule_h)
    local half_l = math.floor((band.w - stem_w) / 2)
    local half_r = band.w - stem_w - half_l
    local button = Button:new{
        text = _(Placeholders.close),
        role = "close",
        width = half_l,
        height = inner_h,
        margin = 0,
        bordersize = 0,
        padding = 0,
        padding_h = 0,
        padding_v = 0,
        radius = nil,
        text_font_face = "cfont",
        text_font_bold = true,
        text_font_size = Layout.font_size_for_pixels(plan.close_font, self._scale),
        show_parent = self,
        callback = function()
            self:requestClose()
        end,
    }
    local reading = self._battery or self:_read_battery()
    self._battery = reading
    -- Icon is a little taller than the Close letters, short enough that the
    -- row keeps comfortable clearance from the T bar and the bottom edge.
    local icon_h = 30
    local icon_w = 90
    local icon = BatteryIcon:new{
        level = reading.level,
        charging = reading.charging,
        width = icon_w,
        height = icon_h,
    }
    self._battery_icon = icon
    local gap = 8
    local close_px = Layout.font_size_for_pixels(plan.close_font, self._scale)
    -- Same face and size as Close. Default TextWidget padding matches the
    -- Close button label, so the two share a visual center line.
    local caption = TextWidget:new{
        text = self:_battery_caption(reading),
        role = "battery_pct",
        face = Font:getFace("cfont", close_px),
        bold = true,
        max_width = math.max(20, half_r - icon_w - gap - 12),
        fgcolor = Blitbuffer.COLOR_BLACK,
    }
    self._battery_label = caption
    local meter = HorizontalGroup:new{
        align = "center",
        icon,
        HorizontalSpan:new{ width = gap },
        caption,
    }
    local left = CenterContainer:new{
        dimen = Geom:new{ w = half_l, h = inner_h },
        button,
    }
    local right = CenterContainer:new{
        dimen = Geom:new{ w = half_r, h = inner_h },
        meter,
    }
    local row = HorizontalGroup:new{ align = "center" }
    row[1] = left
    row[2] = BlackBar:new{ bar_w = stem_w, bar_h = inner_h }
    row[3] = right
    local slot = VerticalGroup:new{ align = "left" }
    slot[1] = LineWidget:new{
        dimen = Geom:new{ w = band.w, h = rule_h },
        background = Blitbuffer.COLOR_BLACK,
    }
    slot[2] = row
    return slot
end

function BoardWidget:_rule(plan)
    return LineWidget:new{
        dimen = Geom:new{ w = plan.screen_w, h = 1 },
        background = Blitbuffer.COLOR_BLACK,
    }
end

function BoardWidget:_build(snap)
    local plan = self._plan
    if self[1] and self[1].free then
        self[1]:free()
    end
    self[1] = nil
    local function band(child, height)
        return Band:new{
            band_w = plan.screen_w,
            band_h = height,
            child,
        }
    end
    local column = VerticalGroup:new{ align = "left" }
    local children = {
        band(self:_paint_clock(snap, plan), plan.sections[1].h),
        self:_rule(plan),
        band(self:_paint_weather(plan), plan.sections[2].h),
        self:_rule(plan),
        band(self:_paint_stocks(plan), plan.sections[3].h),
        band(self:_paint_close(plan), plan.close.h),
    }
    for index, child in ipairs(children) do
        column[index] = child
    end
    self[1] = FrameContainer:new{
        width = plan.screen_w,
        height = plan.screen_h,
        bordersize = 0,
        padding = 0,
        margin = 0,
        radius = 0,
        background = Blitbuffer.COLOR_WHITE,
        column,
    }
    self._snap = snap
    self.dimen = Geom:new{ x = 0, y = 0, w = plan.screen_w, h = plan.screen_h }
    self._clock_region = Geom:new{
        x = 0,
        y = 0,
        w = plan.sections[1].w,
        h = plan.sections[1].h,
    }
    self._close_region = Geom:new{
        x = 0,
        y = plan.close.y,
        w = plan.screen_w,
        h = plan.close.h,
    }
    self._battery_region = Geom:new{
        x = math.floor(plan.screen_w / 2),
        y = plan.close.y,
        w = plan.screen_w - math.floor(plan.screen_w / 2),
        h = plan.close.h,
    }
    self._trusted = snap.trust and snap.trust.trusted and snap.readable or false
end

function BoardWidget:_apply_snapshot(snap, refresh)
    self._snap = snap
    local trusted = snap.trust and snap.trust.trusted and snap.readable or false
    if trusted ~= self._trusted or not self[1] then
        self:_build(snap)
        if refresh then
            UIManager:setDirty(self, "flashui")
        end
        return
    end
    self:_set_role_text("clock_time", self:_time_text(snap))
    self:_set_role_text("clock_date", snap.date_line or "")
    self:_set_role_text("clock_zone", snap.zone_line or "")
    self:_set_role_text("clock_note", Placeholders.clock_note(snap.abbr))
    if not trusted then
        self:_set_role_text("clock_detail", Placeholders.warning_detail(snap.device_utc))
    end
    -- Read the gauge on the existing minute tick only. No extra timer.
    -- If the reading changed, rebuild so the caption and bolt stay centered,
    -- then refresh the whole face once. Otherwise only the clock region is
    -- dirty, same as before.
    if self:_battery_changed() then
        self:_build(snap)
        if refresh then
            if self._full_repaint then
                self._full_repaint = false
                UIManager:setDirty(self, "full")
            else
                UIManager:setDirty(self, "ui")
            end
        end
        return
    end
    if refresh then
        if self._full_repaint then
            self._full_repaint = false
            UIManager:setDirty(self, "full")
        else
            UIManager:setDirty(self, "fast", self._clock_region)
        end
    end
end

function BoardWidget:_each_widget(node, seen, visit)
    if type(node) ~= "table" or seen[node] then
        return
    end
    seen[node] = true
    visit(node)
    for _, child in ipairs(node) do
        self:_each_widget(child, seen, visit)
    end
    if node.label_widget then
        self:_each_widget(node.label_widget, seen, visit)
    end
end

function BoardWidget:_set_role_text(role, text)
    local translated = _(text)
    self:_each_widget(self, {}, function(node)
        if node.role == role and node.setText then
            node:setText(translated)
        elseif node.role == role then
            node.text = translated
        end
    end)
end

function BoardWidget:_register_input(plan)
    local close_ratio = plan.close.h / plan.screen_h
    if close_ratio < 0 then
        close_ratio = 0
    end
    if close_ratio > 1 then
        close_ratio = 1
    end
    local clock_ratio = plan.sections[1].h / plan.screen_h
    local weather = plan.sections[2]
    local refresh_h = weather.h * 0.40
    local refresh_y = weather.y + weather.h * 0.10
    self:registerTouchZones({
        {
            id = "centralboard_close_tap",
            ges = "tap",
            screen_zone = {
                ratio_x = 0,
                ratio_y = 1 - close_ratio,
                ratio_w = 0.5,
                ratio_h = close_ratio,
            },
            overrides = { "centralboard_tap" },
            handler = function()
                self:requestClose()
                return true
            end,
        },
        {
            id = "centralboard_clock_tap",
            ges = "tap",
            screen_zone = {
                ratio_x = 0, ratio_y = 0, ratio_w = 1, ratio_h = clock_ratio,
            },
            overrides = { "centralboard_tap" },
            handler = function()
                self:_light_poke()
                self:_show_board_menu()
                return true
            end,
        },
        {
            id = "centralboard_weather_tap",
            ges = "tap",
            screen_zone = {
                ratio_x = 0,
                ratio_y = refresh_y / plan.screen_h,
                ratio_w = 1,
                ratio_h = refresh_h / plan.screen_h,
            },
            overrides = { "centralboard_tap" },
            handler = function()
                self:_light_poke()
                self:_refresh_weather(true)
                return true
            end,
        },
        {
            id = "centralboard_swipe",
            ges = "swipe",
            screen_zone = { ratio_x = 0, ratio_y = 0, ratio_w = 1, ratio_h = 1 },
            handler = function(gesture)
                if gesture and gesture.direction == "south" then
                    self:requestClose()
                end
                return true
            end,
        },
        {
            id = "centralboard_tap",
            ges = "tap",
            screen_zone = { ratio_x = 0, ratio_y = 0, ratio_w = 1, ratio_h = 1 },
            handler = function()
                self:_light_poke()
                return true
            end,
        },
    })
    if Device:hasKeys() and Device.input and Device.input.group and Device.input.group.Back then
        self.key_events.Close = { { Device.input.group.Back } }
    end
end

function BoardWidget:_log(line)
    BoardLog.append(self._log_path, line)
end

function BoardWidget:_note_fetch(bundle)
    self._last_fetch = {
        when = os.date("!%Y-%m-%dT%H:%M:%SZ"),
        kind = bundle and bundle.kind or nil,
        message = bundle and bundle.message or nil,
        detail = bundle and (bundle.detail or bundle.fallback_detail) or nil,
        endpoint = bundle and bundle.endpoint or nil,
        http_status = bundle and bundle.http_status or nil,
        source = bundle and bundle.source or nil,
        nws_failure = bundle and bundle.nws_failure or nil,
    }
    local fetch = self._last_fetch
    local extra = ""
    if fetch.nws_failure then
        extra = " nws=" .. tostring(fetch.nws_failure.kind) .. " " .. tostring(fetch.nws_failure.detail or "")
    end
    self:_log(string.format("weather %s %s %s%s",
        tostring(fetch.endpoint or ""),
        tostring(fetch.source or fetch.kind or ""),
        tostring(fetch.detail or fetch.message or fetch.kind or ""),
        extra))
end

function BoardWidget:_pending_tasks()
    local count = 0
    if self._clock and self._clock.armed then count = count + 1 end
    if self._weather_poll then count = count + 1 end
    if self._weather_timer then count = count + 1 end
    if self._probe_poll then count = count + 1 end
    if self._city_poll then count = count + 1 end
    if self._light_timer then count = count + 1 end
    if self._quote_poll then count = count + 1 end
    return count
end

function BoardWidget:_health_text()
    local lines = { "Kindle Dashboard" }
    local fetch = self._last_fetch
    if fetch then
        table.insert(lines, "Last weather  " .. tostring(fetch.when or ""))
        table.insert(lines, tostring(fetch.message or fetch.kind or fetch.source or ""))
        if fetch.endpoint then
            table.insert(lines, fetch.endpoint)
        end
        if fetch.detail and fetch.detail ~= fetch.message then
            table.insert(lines, fetch.detail)
        end
        if fetch.nws_failure then
            table.insert(lines, "NWS  " .. tostring(fetch.nws_failure.message or fetch.nws_failure.kind))
            if fetch.nws_failure.detail then
                table.insert(lines, fetch.nws_failure.detail)
            end
            if fetch.nws_failure.endpoint then
                table.insert(lines, fetch.nws_failure.endpoint)
            end
        end
    end
    if self._log_path then
        table.insert(lines, "Log  " .. self._log_path)
    end
    local kb = self._gc_kb or collectgarbage("count")
    table.insert(lines, string.format("Memory  %.0f KB", kb))
    table.insert(lines, string.format("Tasks  %d    ticks  %d", self:_pending_tasks(), self._ticks or 0))
    table.insert(lines, string.format("Tick  %.3f s    max lag  %d s", self._last_tick or 0, self._max_lag or 0))
    table.insert(lines, Quotes.redact(Quotes.key_line(self._settings), Quotes.secrets(self._settings)))
    if self._quote_note then
        table.insert(lines, "Quotes  " .. Quotes.redact(self._quote_note, Quotes.secrets(self._settings)))
    end
    return table.concat(lines, "\n")
end

function BoardWidget:_check_restart()
    local ok, DataStorage = pcall(require, "datastorage")
    if not ok or not DataStorage.getDataDir then
        return
    end
    local dir_ok, dir = pcall(function()
        return DataStorage:getDataDir()
    end)
    if not dir_ok or type(dir) ~= "string" or dir == "" then
        return
    end
    local path = dir .. "/kindledashboard.restart"
    local handle = io.open(path, "r")
    if not handle then
        return
    end
    handle:close()
    os.remove(path)
    self:_save_settings()
    self:_log("restart requested")
    if UIManager.restartKOReader then
        UIManager:restartKOReader()
    end
end

function BoardWidget:_bind_log()
    if self.log_path then
        self._log_path = self.log_path
        return
    end
    if self._log_path then
        return
    end
    local ok, DataStorage = pcall(require, "datastorage")
    if ok and DataStorage.getDataDir then
        local dir_ok, dir = pcall(function() return DataStorage:getDataDir() end)
        if dir_ok and type(dir) == "string" and dir ~= "" then
            local new_log = dir .. "/kindledashboard.log"
            Settings.adopt_file(new_log, dir .. "/centralboard.log")
            self._log_path = new_log
        end
    end
end

function BoardWidget:_load_settings()
    if self.settings_text then
        self._settings = Settings.load(self.settings_text)
        return
    end
    local ok, DataStorage = pcall(require, "datastorage")
    if not ok or not DataStorage.getSettingsDir then
        self._settings = Settings.normalize(nil)
        return
    end
    local dir = DataStorage:getSettingsDir()
    local path = dir .. "/kindledashboard.lua"
    local previous = dir .. "/centralboard.lua"
    self._settings_path = path
    Settings.adopt_file(path, previous)
    local handle = io.open(path, "r")
    local text = handle and handle:read("*a") or nil
    if handle then handle:close() end
    if text == nil then
        local old = io.open(previous, "r")
        text = old and old:read("*a") or nil
        if old then old:close() end
    end
    self._settings = Settings.load(text)
end

function BoardWidget:_save_settings()
    if not self._settings_path then
        return
    end
    local handle = io.open(self._settings_path, "w")
    if not handle then
        return
    end
    handle:write(Settings.dump(self._settings))
    handle:close()
end

function BoardWidget:_zone_snapshot(timestamp)
    return Zones.snapshot(timestamp, self._settings.timezone)
end

function BoardWidget:_wifi_on()
    if self.network_online then
        return self.network_online() and true or false
    end
    local ok, NetworkMgr = pcall(require, "ui/network/manager")
    if not ok or not NetworkMgr or not NetworkMgr.isConnected then
        return false
    end
    local ready, online = pcall(function()
        return NetworkMgr:isConnected()
    end)
    return ready and online and true or false
end

function BoardWidget:_show_weather(view, refresh)
    self._weather = view
    local snap = self._snap or self:_zone_snapshot(self._now())
    self:_build(snap)
    if refresh then
        UIManager:setDirty(self, "ui")
    end
end

function BoardWidget:_stop_pid(pid)
    if not pid then
        return
    end
    local ok, ffiutil = pcall(require, "ffi/util")
    if ok and ffiutil.terminateSubProcess then
        ffiutil.terminateSubProcess(pid)
    end
end

function BoardWidget:_cancel_weather()
    self._weather_gen = (self._weather_gen or 0) + 1
    if self._weather_poll then
        UIManager:unschedule(self._weather_poll)
        self._weather_poll = nil
    end
    if self._weather_timer then
        UIManager:unschedule(self._weather_timer)
        self._weather_timer = nil
    end
    self:_stop_pid(self._weather_pid)
    self._weather_pid = nil
    if self._probe_poll then
        UIManager:unschedule(self._probe_poll)
        self._probe_poll = nil
    end
    self:_stop_pid(self._probe_pid)
    self._probe_pid = nil
    if self._city_poll then
        UIManager:unschedule(self._city_poll)
        self._city_poll = nil
    end
    self:_stop_pid(self._city_pid)
    self._city_pid = nil
end

function BoardWidget:_cancel_quotes()
    if self._quote_poll then
        UIManager:unschedule(self._quote_poll)
        self._quote_poll = nil
    end
    self:_stop_pid(self._quote_pid)
    self._quote_pid = nil
end

function BoardWidget:_quote_rows_from(payload)
    local settings = self._settings
    local rows = {}
    local by_symbol = {}
    for _, item in ipairs(payload and payload.rows or {}) do
        if type(item.symbol) == "string" then
            by_symbol[item.symbol] = item
        end
    end
    for index, symbol in ipairs(settings.symbols or {}) do
        local item = by_symbol[symbol] or {}
        rows[index] = {
            symbol = symbol,
            text = item.text or Placeholders.stock_value,
            feed = item.feed,
            timestamp = item.timestamp,
            stamp = Quotes.short_stamp(item.timestamp, settings.timezone, settings.hour12),
        }
    end
    return rows
end

function BoardWidget:_show_quotes(rows, note)
    self._quotes = rows
    if note then
        self._quote_note = Quotes.redact(note, Quotes.secrets(self._settings))
    end
    local limit = self._plan and self._plan.stocks.max_rows or #rows
    for index = 1, math.min(#rows, limit) do
        self:_set_role_text("stock_value_" .. index, Quotes.value_line(rows[index].symbol, rows[index]))
        self:_set_role_text("stock_name_" .. index, Quotes.label(rows[index].symbol))
        local via = Quotes.via_line(rows[index].symbol, rows[index])
        if via then
            self:_set_role_text("stock_via_" .. index, via)
        end
    end
    if self._quote_note then
        self:_set_role_text("stocks_connected", self._quote_note)
    end
end

function BoardWidget:_restore_quote_cache()
    local cache = self._settings and self._settings.quote_cache
    if type(cache) ~= "table" then
        return
    end
    local settings = self._settings
    local rows = Quotes.rows_from_cache(cache, settings.symbols, settings.timezone, settings.hour12)
    if #rows == 0 then
        return
    end
    self._quotes = rows
    if type(cache.fetched_at) == "number" then
        self._quotes_at = cache.fetched_at
    end
    local now = (self._now or os.time)()
    local note = type(cache.note) == "string" and cache.note or nil
    self._quote_note = Quotes.session_note(Quotes.redact(note, Quotes.secrets(settings)), now)
end

function BoardWidget:_refresh_quotes(force)
    if self._closed or not self._settings then
        return
    end
    local now = self._now()
    local last = self._quotes_at
    if type(last) ~= "number" and self._settings.quote_cache then
        last = self._settings.quote_cache.fetched_at
    end
    if Quotes.in_session(now) then
        if not force and not Quotes.due(now, last, true) then
            return
        end
    else
        if not Quotes.closed_fetch_needed(now, last) then
            return
        end
        if self._quotes_closed_tried then
            return
        end
    end
    local provider = self._settings.quote_provider
    if provider ~= "finnhub" and provider ~= "alpaca" then
        return
    end
    local function mark_closed_try()
        if not Quotes.in_session(now) then
            self._quotes_closed_tried = true
        end
    end
    if provider == "finnhub" and (self._settings.finnhub_token or "") == "" then
        self:_show_quotes(self._quotes or {}, "Finnhub key not set")
        mark_closed_try()
        return
    end
    if provider == "alpaca" and ((self._settings.alpaca_key or "") == "" or (self._settings.alpaca_secret or "") == "") then
        self:_show_quotes(self._quotes or {}, "Alpaca key not set")
        mark_closed_try()
        return
    end
    if self._quote_poll then
        return
    end
    local ok, ffiutil = pcall(require, "ffi/util")
    if not ok or not ffiutil.runInSubProcess then
        self:_show_quotes(self._quotes or {}, "Quote request could not start")
        mark_closed_try()
        return
    end
    local settings = self._settings
    local Json = require("jsonmini")
    local pid, fd = ffiutil.runInSubProcess(function(_, write_fd)
        local function report(payload)
            ffiutil.writeToFD(write_fd, Json.encode(payload), true)
        end
        local ran, err = pcall(function()
            local Tls = require("tlsfetch")
            local QuotesChild = require("quotes")
            local cafile = Tls.find_cafile()
            local function get(url, headers)
                local code, body, kind = Tls.get(url, cafile, 12, headers)
                local detail = kind == "http" and ("HTTP " .. tostring(code)) or kind
                return code, body, kind, detail
            end
            local rows = {}
            local failure
            if settings.quote_provider == "finnhub" then
                local Finnhub = require("finnhub")
                for _, symbol in ipairs(settings.symbols or {}) do
                    local ticker = QuotesChild.ticker(symbol)
                    if not ticker then
                        rows[#rows + 1] = { symbol = symbol, text = "No data" }
                    else
                        local code, body, kind = get(Finnhub.quote_url(ticker, settings.finnhub_token))
                        local parsed = (not kind and code == 200) and Finnhub.parse_quote(body) or nil
                        if parsed then
                            rows[#rows + 1] = QuotesChild.present_row(symbol, parsed)
                        else
                            rows[#rows + 1] = { symbol = symbol, text = "No data" }
                            if not failure then
                                failure = kind or ("HTTP " .. tostring(code))
                            end
                        end
                    end
                end
            else
                local Alpaca = require("alpaca")
                local tickers = {}
                for _, symbol in ipairs(settings.symbols or {}) do
                    local ticker = QuotesChild.ticker(symbol)
                    if ticker then
                        tickers[#tickers + 1] = ticker
                    end
                end
                local map = {}
                if #tickers > 0 then
                    local code, body, kind = get(
                        Alpaca.snapshots_url(tickers),
                        Alpaca.headers(settings.alpaca_key, settings.alpaca_secret)
                    )
                    if not kind and code == 200 then
                        map = Alpaca.parse_snapshots(body) or {}
                    else
                        failure = kind or ("HTTP " .. tostring(code))
                    end
                end
                for _, symbol in ipairs(settings.symbols or {}) do
                    local ticker = QuotesChild.ticker(symbol)
                    local parsed = ticker and map[ticker] or nil
                    if parsed then
                        rows[#rows + 1] = QuotesChild.present_row(symbol, parsed)
                    else
                        rows[#rows + 1] = { symbol = symbol, text = "No data" }
                    end
                end
            end
            report({ rows = rows, failure = failure, provider = settings.quote_provider })
        end)
        if not ran then
            report({ rows = {}, failure = "request failed" })
        end
    end, true)
    if not pid then
        self:_show_quotes(self._quotes or {}, "Quote request could not start")
        return
    end
    if not Quotes.in_session(now) then
        self._quotes_closed_tried = true
    end
    self._quote_pid = pid
    self._quote_gen = (self._quote_gen or 0) + 1
    local quote_gen = self._quote_gen
    self._quote_poll = function()
        if self._closed or self._quote_gen ~= quote_gen then
            return
        end
        if ffiutil.isSubProcessDone(pid) then
            self._quote_poll = nil
            self._quote_pid = nil
            local raw = ffiutil.readAllFromFD(fd) or ""
            raw = Quotes.redact(raw, Quotes.secrets(settings))
            local decoded = Json.decode(raw) or {}
            self._quotes_at = self._now()
            local note = provider == "alpaca" and "Alpaca · IEX" or "Finnhub"
            if decoded.failure then
                note = (provider == "alpaca" and "Alpaca" or "Finnhub") .. " · " .. tostring(decoded.failure)
            end
            local rows = self:_quote_rows_from(decoded)
            if Quotes.has_quote_data(rows) then
                self._settings.quote_cache = Quotes.make_cache(rows, self._quotes_at, provider, note)
                self:_save_settings()
                self:_show_quotes(rows, Quotes.session_note(note, self._now()))
            else
                self:_show_quotes(self._quotes or rows, Quotes.session_note(note, self._now()))
            end
            self:_log("quotes " .. provider .. " " .. Quotes.redact(tostring(decoded.failure or "ok"), Quotes.secrets(settings)))
            return
        end
        UIManager:scheduleIn(0.25, self._quote_poll)
    end
    UIManager:scheduleIn(0.25, self._quote_poll)
end

function BoardWidget:_edit_watchlist()
    local ButtonDialog = require("ui/widget/buttondialog")
    local settings = self._settings
    local limit = self._plan.stocks.max_rows or 5
    local buttons = {}
    for index, symbol in ipairs(settings.symbols or {}) do
        local shown = Quotes.label(symbol)
        local proxy = Quotes.proxy(symbol)
        if proxy then
            shown = shown .. "  via " .. proxy.via
        end
        buttons[#buttons + 1] = {{ text = index .. ". " .. shown, callback = function()
            UIManager:close(self._watch_dialog)
            self:_watch_item(index)
        end }}
    end
    buttons[#buttons + 1] = {{ text = "Add symbol", callback = function()
        UIManager:close(self._watch_dialog)
        if #(settings.symbols or {}) >= limit then
            self:_note("This screen fits " .. limit .. " rows. Remove one before adding another.")
            return
        end
        self:_ask_text("Symbol", "", function(value)
            local clean = Settings.clean_symbol(value or "")
            if not clean then
                self:_note("That symbol is empty or uses characters this list does not keep. Nothing was added.")
                return
            end
            for _, existing in ipairs(settings.symbols) do
                if existing:lower() == clean:lower() then
                    self:_note("That symbol is already on the list. Nothing was added.")
                    return
                end
            end
            settings.symbols[#settings.symbols + 1] = clean
            self._quotes_at = nil
            self._quotes_closed_tried = nil
            self:_save_settings()
            self:_rebuild_face()
            self:_refresh_quotes(true)
        end)
    end }}
    self._watch_dialog = ButtonDialog:new{
        title = "Watchlist. This screen fits " .. limit .. " rows. DIA, ONEQ, and SPY show index names and percent change, not the fund price.",
        buttons = buttons,
    }
    UIManager:show(self._watch_dialog)
end

function BoardWidget:_watch_item(index)
    local ButtonDialog = require("ui/widget/buttondialog")
    local settings = self._settings
    local symbol = settings.symbols[index]
    local buttons = {
        {{ text = "Move up", callback = function()
            if index > 1 then
                settings.symbols[index], settings.symbols[index - 1] = settings.symbols[index - 1], settings.symbols[index]
                self:_save_settings()
                self:_rebuild_face()
            end
            UIManager:close(self._watch_item_dialog)
        end }},
        {{ text = "Move down", callback = function()
            if index < #settings.symbols then
                settings.symbols[index], settings.symbols[index + 1] = settings.symbols[index + 1], settings.symbols[index]
                self:_save_settings()
                self:_rebuild_face()
            end
            UIManager:close(self._watch_item_dialog)
        end }},
        {{ text = "Remove", callback = function()
            table.remove(settings.symbols, index)
            self._quotes_at = nil
            self._quotes_closed_tried = nil
            self:_save_settings()
            UIManager:close(self._watch_item_dialog)
            self:_rebuild_face()
            self:_refresh_quotes(true)
        end }},
    }
    self._watch_item_dialog = ButtonDialog:new{
        title = Quotes.label(symbol),
        buttons = buttons,
    }
    UIManager:show(self._watch_item_dialog)
end

function BoardWidget:_refresh_weather(manual)
    if self._closed then
        return
    end
    self:_cancel_weather()
    if self._weather_timer then
        UIManager:unschedule(self._weather_timer)
        self._weather_timer = nil
    end
    local gen = self._weather_gen
    if not self:_wifi_on() then
        if self._settings.weather_cache then
            local cached = self._settings.weather_cache
            cached.detail = "Saved copy. Wi-Fi is off, so this was not updated."
            if cached.obs_line and not cached.obs_line:find("delayed", 1, true) then
                cached.obs_line = cached.obs_line .. "  ·  delayed"
                cached.delayed = true
            end
            self:_show_weather(cached, true)
        else
            local offline = { kind = "offline", message = "Wi-Fi not connected" }
            self:_note_fetch(offline)
            self:_show_weather(Nws.present(offline, self._now(), self._settings.timezone, self._settings.units, self._settings.location_name), true)
        end
        return
    end
    self:_show_weather({
        status = "loading",
        place = self._settings.location_name,
        message = "Fetching weather",
        detail = "The clock stays live while this runs",
    }, manual and true or false)
    local settings = self._settings
    local function deliver(bundle)
        if self._closed or self._weather_gen ~= gen then
            return
        end
        self:_note_fetch(bundle)
        local view = Nws.present(bundle, self._now(), settings.timezone, settings.units, settings.location_name)
        Nws.apply_clock_style(view, settings.hour12)
        if view.status == "ready" then
            self._settings.weather_cache = view
            self:_save_settings()
        end
        self:_show_weather(view, true)
        collectgarbage("step", 200)
        if view.status == "ready" then
            self._weather_timer = function()
                if not self._closed then
                    self:_refresh_weather(false)
                end
            end
            local minutes = self._settings.weather_minutes or 15
            UIManager:scheduleIn(minutes * 60, self._weather_timer)
        end
    end
    if self.weather_runner then
        self.weather_runner(deliver)
        return
    end
    local ok, ffiutil = pcall(require, "ffi/util")
    if not ok or not ffiutil.runInSubProcess then
        deliver({ kind = "error", message = "Weather request could not start" })
        return
    end
    local Json = require("jsonmini")
    local pid, fd = ffiutil.runInSubProcess(function(_, write_fd)
        local function report(bundle)
            ffiutil.writeToFD(write_fd, Json.encode(bundle), true)
        end
        local ok, err = pcall(function()
            local Tls = require("tlsfetch")
            local cafile = Tls.find_cafile()
            local function get(url)
                if not cafile then
                    return nil, nil, "tls", "CA bundle was not found. Certificate checks stay on."
                end
                return Tls.get(url, cafile, 12)
            end
            report(Nws.fetch_with_fallback(get, settings.latitude, settings.longitude, settings.timezone))
        end)
        if not ok then
            report({ kind = "error", message = "Weather request failed", detail = tostring(err) })
        end
    end, true)
    if not pid then
        deliver({ kind = "error", message = "Weather request could not start" })
        return
    end
    self._weather_pid = pid
    self._weather_poll = function()
        if self._closed or self._weather_gen ~= gen then
            return
        end
        if ffiutil.isSubProcessDone(pid) then
            self._weather_poll = nil
            local raw = ffiutil.readAllFromFD(fd)
            self._weather_pid = nil
            local decoded = Json.decode(raw or "")
            if not decoded then
                decoded = { kind = "error", message = "Weather reply was empty", detail = tostring(raw or ""):sub(1, 180) }
            end
            deliver(decoded)
            return
        end
        UIManager:scheduleIn(0.25, self._weather_poll)
    end
    UIManager:scheduleIn(0.25, self._weather_poll)
end

function BoardWidget:_powerd()
    if self.power_device then
        return self.power_device
    end
    if Device.getPowerDevice then
        local ok, powerd = pcall(function()
            return Device:getPowerDevice()
        end)
        if ok then
            return powerd
        end
    end
end

function BoardWidget:_cancel_light_timer()
    if self._light_timer then
        UIManager:unschedule(self._light_timer)
        self._light_timer = nil
    end
end

function BoardWidget:_begin_light()
    local ok, err = pcall(function()
        self._light = Frontlight.capture(self:_powerd())
        if self._settings.light_on_open ~= "keep" then
            Frontlight.turn_off(self._light)
        end
    end)
    if not ok then
        self._light = nil
        self:_log("frontlight unavailable " .. tostring(err))
    end
end

function BoardWidget:_restore_light()
    self:_cancel_light_timer()
    if not self._light then
        return
    end
    local saved = self._light
    self._light = nil
    pcall(function()
        Frontlight.restore(saved)
    end)
end

function BoardWidget:_light_arm()
    if not self._light or self._closed then
        return
    end
    self:_cancel_light_timer()
    local seconds = self._settings.light_seconds or 60
    self._light_timer = function()
        self._light_timer = nil
        if self._closed then
            return
        end
        Frontlight.turn_off(self._light)
    end
    UIManager:scheduleIn(seconds, self._light_timer)
end

function BoardWidget:_light_poke()
    if self._closed or not self._light then
        return
    end
    if self._settings.light_on_open == "keep" then
        return
    end
    if Frontlight.turn_on_temporary(self._light) then
        self:_light_arm()
    end
end

function BoardWidget:_apply_light_mode()
    if self._settings.light_on_open == "keep" then
        self:_restore_light()
        self:_begin_light()
        return
    end
    if not self._light then
        self:_begin_light()
        return
    end
    Frontlight.turn_off(self._light)
end

function BoardWidget:init()
    self._closed = false
    self._ticks = 0
    self._max_lag = 0
    self._last_tick = 0
    self:_bind_log()
    self:_load_settings()
    self:_restore_quote_cache()
    self:_begin_light()
    self._twelve = self._settings.hour12
    self._scale = dpi_scale(Screen)
    self._now = self.now or os.time
    local width, height = screen_size(Screen)
    self._plan = Layout.plan(width, height)
    self._awake_mode = "unchanged"
    local snap = self:_zone_snapshot(self._now())
    self._hold = Awake.hold({
        is_kindle = function()
            return Device.isKindle and Device:isKindle() and true or false
        end,
        get_screensaver = Awake.kindle_get_screensaver,
        set_screensaver = Awake.kindle_set_screensaver,
    })
    self._awake_mode = self._hold.screensaver
    self:_hold_keepalive()
    self:_hold_standby()
    self:_poke_kindle_t1()
    self:_build(snap)
    self:_register_input(self._plan)

    self._clock = MinuteClock.new({
        now = function()
            return self._now()
        end,
        schedule = function(delay, action)
            UIManager:scheduleIn(delay, action)
        end,
        unschedule = function(action)
            UIManager:unschedule(action)
        end,
        snapshot = function()
            return self:_zone_snapshot(self._now())
        end,
        on_minute = function(snapshot)
            if self._closed then
                return
            end
            local started = os.clock()
            local now_ts = self._now()
            local gap = self._prev_tick_at and (now_ts - self._prev_tick_at) or 0
            self._prev_tick_at = now_ts
            if gap > (self._max_lag or 0) then
                self._max_lag = gap
            end
            self._ticks = (self._ticks or 0) + 1
            local hour_key = string.format("%04d%02d%02d%02d", snapshot.year or 0, snapshot.month or 0, snapshot.day or 0, snapshot.hour or 0)
            if self._full_hour ~= hour_key then
                self._full_hour = hour_key
                self._full_repaint = self._ticks > 1
            end
            self:_check_restart()
            if self._closed then
                return
            end
            self:_poke_kindle_t1()
            self:_apply_snapshot(self:_zone_snapshot(self._now()), true)
            self:_refresh_quotes(false)
            if snapshot.hour and self._ticks > 1 and self._ticks % 60 == 0 then
                collectgarbage("collect")
            end
            self._last_tick = os.clock() - started
            self._gc_kb = collectgarbage("count")
            collectgarbage("step", 80)
            if gap >= 300 then
                self:_log(string.format("LATE tick %d lag=%ds", self._ticks, gap))
            end
            if self._ticks % 10 == 0 or gap >= 90 or self._last_tick > 0.4 then
                self:_log(string.format("tick %d lag=%ds work=%.3fs gc=%.0fKB tasks=%d",
                    self._ticks, gap, self._last_tick, self._gc_kb, self:_pending_tasks()))
            end
        end,
    })
    self._clock:arm(snap)
    if self.preview_weather then
        Nws.apply_clock_style(self.preview_weather, self._twelve)
        self:_show_weather(self.preview_weather, false)
    else
        self:_refresh_weather(false)
    end
    self:_refresh_quotes(true)
end

function BoardWidget:isClosed()
    return self._closed and true or false
end

function BoardWidget:requestClose()
    if self._closed then
        return true
    end
    self._closed = true
    self:_restore_light()
    if self._details then
        UIManager:close(self._details)
        self._details = nil
    end
    self:_cancel_weather()
    self:_cancel_quotes()
    if self._weather_timer then
        UIManager:unschedule(self._weather_timer)
    end
    if self._clock then
        self._clock:stop()
    end
    self:_release_standby()
    if self._hold then
        self._hold:release()
    end
    self:_release_keepalive()
    UIManager:close(self, "flashui")
    return true
end

function BoardWidget:onClose()
    self:requestClose()
    return true
end

function BoardWidget:_rebuild_face()
    local snap = self:_zone_snapshot(self._now())
    self._twelve = self._settings.hour12
    if self._weather then
        Nws.apply_clock_style(self._weather, self._twelve)
    end
    self:_build(snap)
    UIManager:setDirty(self, "flashui")
end

function BoardWidget:_ask_text(title, current, done)
    local InputDialog = require("ui/widget/inputdialog")
    local dialog
    dialog = InputDialog:new{
        title = title,
        input = current or "",
        buttons = {{
            { text = "Cancel", callback = function() UIManager:close(dialog) end },
            { text = "Save", callback = function()
                local value = dialog:getInputText()
                UIManager:close(dialog)
                done(value)
            end },
        }},
    }
    UIManager:show(dialog)
end

function BoardWidget:_open_settings()
    local ButtonDialog = require("ui/widget/buttondialog")
    local settings = self._settings
    local dialog
    dialog = ButtonDialog:new{
        title = string.format("%s\n%.4f, %.4f\n%s\n%s, %s",
            settings.location_name, settings.latitude, settings.longitude, settings.timezone,
            settings.units == "C" and "Celsius" or "Fahrenheit",
            settings.hour12 and "12-hour" or "24-hour"),
        buttons = {
            {{ text = "Rename place", callback = function()
                UIManager:close(dialog)
                self:_ask_text("Place name", settings.location_name, function(value)
                    if value and value ~= "" then
                        settings.location_name = value
                        self:_save_settings()
                        self:_rebuild_face()
                    end
                end)
            end }},
            {{ text = "Enter coordinates", callback = function()
                UIManager:close(dialog)
                self:_ask_text("Latitude, longitude", string.format("%.4f, %.4f", settings.latitude, settings.longitude), function(value)
                    local lat, lon = value:match("^%s*([%+%-]?%d+%.?%d*)%s*[, ]%s*([%+%-]?%d+%.?%d*)%s*$")
                    lat, lon = tonumber(lat), tonumber(lon)
                    if not lat or not lon or lat < -90 or lat > 90 or lon < -180 or lon > 180 then
                        self:_note("Those coordinates are not usable. Nothing was saved.")
                        return
                    end
                    settings.latitude = lat
                    settings.longitude = lon
                    settings.weather_cache = nil
                    self:_save_settings()
                    self:_rebuild_face()
                    self:_refresh_weather(true)
                end)
            end }},
            {{ text = "Search for a city", callback = function()
                UIManager:close(dialog)
                self:_search_city()
            end }},
            {{ text = "Time zone", callback = function()
                UIManager:close(dialog)
                self:_pick_zone()
            end }},
            {{ text = settings.units == "C" and "Use Fahrenheit" or "Use Celsius", callback = function()
                settings.units = settings.units == "C" and "F" or "C"
                settings.weather_cache = nil
                self:_save_settings()
                UIManager:close(dialog)
                self:_refresh_weather(true)
            end }},
            {{ text = "Stocks", callback = function()
                UIManager:close(dialog)
                self:_open_stocks()
            end }},
            {{ text = "Weather refresh: " .. tostring(settings.weather_minutes) .. " min", callback = function()
                local next_minutes = { [10] = 15, [15] = 30, [30] = 60, [60] = 10 }
                settings.weather_minutes = next_minutes[settings.weather_minutes] or 15
                self:_save_settings()
                UIManager:close(dialog)
            end }},
            {{ text = settings.hour12 and "Use 24-hour clock" or "Use 12-hour clock", callback = function()
                settings.hour12 = not settings.hour12
                self:_save_settings()
                UIManager:close(dialog)
                self:_rebuild_face()
            end }},
            {{ text = settings.open_on_start and "Open when KOReader starts: on" or "Open when KOReader starts: off", callback = function()
                settings.open_on_start = not settings.open_on_start
                self:_save_settings()
                UIManager:close(dialog)
            end }},
            {{ text = settings.light_on_open == "keep" and "Light on open: keep" or "Light on open: off", callback = function()
                settings.light_on_open = settings.light_on_open == "keep" and "off" or "keep"
                self:_save_settings()
                UIManager:close(dialog)
                self:_apply_light_mode()
            end }},
            {{ text = "Tap light: " .. tostring(settings.light_seconds) .. "s", callback = function()
                local next_seconds = { [30] = 60, [60] = 120, [120] = 30 }
                settings.light_seconds = next_seconds[settings.light_seconds] or 60
                self:_save_settings()
                UIManager:close(dialog)
                if self._light_timer then
                    self:_light_arm()
                end
            end }},
        },
    }
    UIManager:show(dialog)
end

function BoardWidget:_feed_label(provider)
    if provider == "finnhub" then
        return "Finnhub"
    end
    if provider == "alpaca" then
        return "Alpaca"
    end
    return "None"
end

function BoardWidget:_key_is_saved()
    local settings = self._settings
    if settings.quote_provider == "finnhub" then
        return (settings.finnhub_token or "") ~= ""
    end
    if settings.quote_provider == "alpaca" then
        return (settings.alpaca_key or "") ~= "" and (settings.alpaca_secret or "") ~= ""
    end
    return false
end

function BoardWidget:_save_api_key()
    local settings = self._settings
    if settings.quote_provider == "none" then
        self:_note("Choose Finnhub or Alpaca under Feed first. No key was saved.")
        return
    end
    if settings.quote_provider == "alpaca" then
        self:_ask_text("Alpaca API key id", "", function(value)
            settings.alpaca_key = Settings.normalize({ alpaca_key = value or "" }).alpaca_key
            self:_save_settings()
            self:_ask_text("Alpaca API secret", "", function(secret)
                settings.alpaca_secret = Settings.normalize({ alpaca_secret = secret or "" }).alpaca_secret
                self._quotes_at = nil
                self._quotes_closed_tried = nil
                self:_save_settings()
                self:_note(self:_key_is_saved() and "API key saved. It is not shown again." or "API key was not saved.")
                self:_refresh_quotes(true)
            end)
        end)
        return
    end
    self:_ask_text("Finnhub API key", "", function(value)
        settings.finnhub_token = Settings.normalize({ finnhub_token = value or "" }).finnhub_token
        self._quotes_at = nil
        self._quotes_closed_tried = nil
        self:_save_settings()
        self:_note((settings.finnhub_token or "") ~= "" and "API key saved. It is not shown again." or "API key was not saved.")
        self:_refresh_quotes(true)
    end)
end

function BoardWidget:_open_stocks()
    local ButtonDialog = require("ui/widget/buttondialog")
    local settings = self._settings
    local function choose(provider)
        settings.quote_provider = provider
        self._quotes_at = nil
        self._quotes_closed_tried = nil
        self:_save_settings()
        UIManager:close(self._stocks_dialog)
        self:_rebuild_face()
        self:_refresh_quotes(true)
        self:_open_stocks()
    end
    local function mark(provider, label)
        if settings.quote_provider == provider then
            return label .. "  ·  on"
        end
        return label
    end
    self._stocks_dialog = ButtonDialog:new{
        title = "Stocks\nFeed: " .. self:_feed_label(settings.quote_provider),
        buttons = {
            {{ text = mark("none", "Feed: None"), callback = function() choose("none") end }},
            {{ text = mark("finnhub", "Feed: Finnhub"), callback = function() choose("finnhub") end }},
            {{ text = mark("alpaca", "Feed: Alpaca"), callback = function() choose("alpaca") end }},
            {{ text = self:_key_is_saved() and "API key: saved" or "API key", callback = function()
                UIManager:close(self._stocks_dialog)
                self:_save_api_key()
            end }},
            {{ text = "Watchlist", callback = function()
                UIManager:close(self._stocks_dialog)
                self:_edit_watchlist()
            end }},
        },
    }
    UIManager:show(self._stocks_dialog)
end

function BoardWidget:_pick_zone()
    local ButtonDialog = require("ui/widget/buttondialog")
    local buttons = {}
    for _, zone in ipairs(Zones.list) do
        local id = zone.id
        buttons[#buttons + 1] = {{ text = zone.label .. "  " .. id, callback = function()
            self._settings.timezone = id
            self:_save_settings()
            UIManager:close(self._zone_dialog)
            self:_rebuild_face()
        end }}
    end
    self._zone_dialog = ButtonDialog:new{
        title = "Display timezone. The Kindle's own timezone is not changed.",
        buttons = buttons,
    }
    UIManager:show(self._zone_dialog)
end

function BoardWidget:_search_city()
    self:_ask_text("City name", "", function(name)
        if not name or name == "" then
            return
        end
        local Geocode = require("geocode")
        local function show_matches(body, err)
            if err == "tls" then
                self:_note("Certificate check failed. City search was not accepted.")
                return
            end
            if err or not body or not Geocode.readable(body) then
                self:_note("City search failed. Check the Wi-Fi connection and try again. Nothing was saved.")
                return
            end
            local matches = Geocode.parse(body)
            if #matches == 0 then
                self:_note("No matching city. Try another name or enter coordinates. Nothing was saved.")
                return
            end
            local ButtonDialog = require("ui/widget/buttondialog")
            local buttons = {}
            for _, match in ipairs(matches) do
                local chosen = match
                buttons[#buttons + 1] = {{ text = chosen.label, callback = function()
                    self._settings.location_name = chosen.name
                    self._settings.latitude = chosen.latitude
                    self._settings.longitude = chosen.longitude
                    if Zones.get(chosen.timezone) then
                        self._settings.timezone = chosen.timezone
                    end
                    self._settings.weather_cache = nil
                    self:_save_settings()
                    UIManager:close(self._city_dialog)
                    self:_rebuild_face()
                    self:_refresh_weather(true)
                    if not Zones.get(chosen.timezone) then
                        self:_note("That place was saved. Its timezone is not in this plugin's list, so the clock zone was left as " .. self._settings.timezone .. ".")
                    end
                end }}
            end
            self._city_dialog = ButtonDialog:new{ title = "Which place?", buttons = buttons }
            UIManager:show(self._city_dialog)
        end
        if self.geocode_runner then
            local queries = { name }
            for _, retry in ipairs(Geocode.retries(name)) do
                queries[#queries + 1] = retry
            end
            local attempt
            attempt = function(index)
                self.geocode_runner(queries[index], function(body, err)
                    if not err and body and Geocode.readable(body) and #Geocode.parse(body) == 0
                        and queries[index + 1] then
                        attempt(index + 1)
                        return
                    end
                    show_matches(body, err)
                end)
            end
            attempt(1)
            return
        end
        local ok, ffiutil = pcall(require, "ffi/util")
        if not ok or not ffiutil.runInSubProcess then
            self:_note("City search needs KOReader's network tools. Enter coordinates instead. Nothing was saved.")
            return
        end
        if not self:_wifi_on() then
            self:_note("No Wi-Fi. City search was not started.")
            return
        end
        if self._city_poll then
            UIManager:unschedule(self._city_poll)
            self._city_poll = nil
        end
        self:_stop_pid(self._city_pid)
        local queries = { name }
        for _, retry in ipairs(Geocode.retries(name)) do
            queries[#queries + 1] = retry
        end
        local pid, fd = ffiutil.runInSubProcess(function(_, write_fd)
            local Tls = require("tlsfetch")
            local Lookup = require("geocode")
            local cafile = Tls.find_cafile()
            local code, body, err
            for index, query in ipairs(queries) do
                code, body, err = Tls.get(Lookup.url(query), cafile, 8)
                -- Retry only after a good reply with no matches. A failed
                -- request stops here and is reported as a failed search.
                local no_matches = not err and code == 200 and body
                    and Lookup.readable(body) and #Lookup.parse(body) == 0
                if not no_matches or index == #queries then
                    break
                end
            end
            ffiutil.writeToFD(write_fd, (err or "") .. "\n" .. tostring(code) .. "\n" .. (body or ""), true)
        end, true)
        if not pid then
            self:_note("City search could not start.")
            return
        end
        self._city_pid = pid
        self._city_poll = function()
            if self._closed then
                self:_stop_pid(pid)
                self._city_poll = nil
                return
            end
            if ffiutil.isSubProcessDone(pid) then
                self._city_poll = nil
                self._city_pid = nil
                local raw = ffiutil.readAllFromFD(fd) or ""
                local err, code, body = raw:match("^([^\n]*)\n([^\n]*)\n(.*)$")
                if err == "tls" then
                    show_matches(nil, "tls")
                elseif tonumber(code) ~= 200 then
                    show_matches(nil, "error")
                else
                    show_matches(body, nil)
                end
                return
            end
            UIManager:scheduleIn(0.25, self._city_poll)
        end
        UIManager:scheduleIn(0.25, self._city_poll)
    end)
end

function BoardWidget:_test_connection()
    if self._closed then
        return
    end
    local ok, ffiutil = pcall(require, "ffi/util")
    if not ok or not ffiutil.runInSubProcess then
        self:_note("Test connection needs KOReader's network tools.")
        return
    end
    if self._probe_poll then
        UIManager:unschedule(self._probe_poll)
        self._probe_poll = nil
    end
    self:_stop_pid(self._probe_pid)
    self:_note("Testing example.com and api.weather.gov. The clock stays live.")
    local Json = require("jsonmini")
    local pid, fd = ffiutil.runInSubProcess(function(_, write_fd)
        local function report(payload)
            ffiutil.writeToFD(write_fd, Json.encode(payload), true)
        end
        local ran, err = pcall(function()
            local Tls = require("tlsfetch")
            local cafile = Tls.find_cafile()
            local rows = {}
            for _, probe in ipairs(Tls.PROBES) do
                local code, _, kind, detail = Tls.get(probe.url, cafile, 12)
                rows[#rows + 1] = {
                    name = probe.name,
                    url = probe.url,
                    code = code,
                    kind = kind,
                    detail = detail,
                    summary = kind and Tls.short(kind, code) or ("HTTP " .. tostring(code)),
                }
            end
            report({ probes = rows })
        end)
        if not ran then
            report({ error = tostring(err) })
        end
    end, true)
    if not pid then
        self:_note("Test connection could not start.")
        return
    end
    self._probe_pid = pid
    self._probe_poll = function()
        if self._closed then
            self:_stop_pid(pid)
            self._probe_poll = nil
            return
        end
        if ffiutil.isSubProcessDone(pid) then
            self._probe_poll = nil
            self._probe_pid = nil
            local raw = ffiutil.readAllFromFD(fd) or ""
            local decoded = Json.decode(raw) or {}
            local lines = {}
            if decoded.error then
                lines[1] = decoded.error
            end
            for _, row in ipairs(decoded.probes or {}) do
                lines[#lines + 1] = row.name .. "  " .. tostring(row.summary or "")
                if row.detail then
                    lines[#lines + 1] = row.detail
                end
                self:_log("probe " .. tostring(row.url) .. " " .. tostring(row.summary) .. " " .. tostring(row.detail or ""))
            end
            if #lines == 0 then
                lines[1] = "Test connection returned nothing. " .. raw:sub(1, 160)
            end
            self:_note(table.concat(lines, "\n"))
            return
        end
        UIManager:scheduleIn(0.25, self._probe_poll)
    end
    UIManager:scheduleIn(0.25, self._probe_poll)
end

function BoardWidget:_set_date_time()
    local DateTimeWidget = require("ui/widget/datetimewidget")
    local now = self:_zone_snapshot(self._now())
    if not now.readable then
        self:_note("The device clock cannot be read, so a starting date was not offered. Nothing was changed.")
        return
    end
    UIManager:show(DateTimeWidget:new{
        year = now.year,
        month = now.month,
        day = now.day,
        title_text = "Date in " .. self._settings.timezone,
        info_text = "Wall date in the selected timezone. UTC is confirmed on the next step. Opening this does not change the clock.",
        ok_text = "Next",
        callback = function(value)
            self:_set_clock_time(value.year, value.month, value.day)
        end,
    })
end

function BoardWidget:_set_clock_time(year, month, day)
    local DateTimeWidget = require("ui/widget/datetimewidget")
    local now = self:_zone_snapshot(self._now())
    UIManager:show(DateTimeWidget:new{
        hour = now.hour or 12,
        min = now.min or 0,
        title_text = "Time in " .. self._settings.timezone,
        info_text = "Wall time in the selected timezone.",
        ok_text = "Review",
        callback = function(value)
            self:_review_clock(year, month, day, value.hour, value.min, nil)
        end,
    })
end

function BoardWidget:_review_clock(year, month, day, hour, min, choice_ts)
    local ClockSet = require("clockset")
    local proposal = ClockSet.propose(self._settings.timezone, year, month, day, hour, min, choice_ts)
    if proposal.ambiguous then
        local ButtonDialog = require("ui/widget/buttondialog")
        local buttons = {}
        for _, option in ipairs(proposal.options) do
            buttons[#buttons + 1] = {{ text = option.label, callback = function()
                UIManager:close(self._ambiguous_dialog)
                self:_review_clock(year, month, day, hour, min, option.ts)
            end }}
        end
        self._ambiguous_dialog = ButtonDialog:new{ title = proposal.message, buttons = buttons }
        UIManager:show(self._ambiguous_dialog)
        return
    end
    if not proposal.ok then
        self:_note(proposal.message)
        return
    end
    local ConfirmBox = require("ui/widget/confirmbox")
    UIManager:show(ConfirmBox:new{
        text = proposal.summary,
        ok_text = "Set clock",
        cancel_text = "Don't change",
        ok_callback = function()
            local result = ClockSet.apply(proposal, function(y, m, d, h, n, s)
                if not Device.setDateTime then
                    return nil
                end
                return Device:setDateTime(y, m, d, h, n, s)
            end, function()
                return self._now()
            end)
            self:_note(result.message)
            if result.ok and self._clock then
                self._clock:refresh()
            end
        end,
    })
end

function BoardWidget:_note(text)
    local InfoMessage = require("ui/widget/infomessage")
    UIManager:show(InfoMessage:new{ text = text })
end

function BoardWidget:_show_board_menu()
    local ButtonDialog = require("ui/widget/buttondialog")
    local dialog
    dialog = ButtonDialog:new{
        title = "Kindle Dashboard",
        buttons = {
            {{ text = "Set date and time", callback = function()
                UIManager:close(dialog)
                self:_set_date_time()
            end }},
            {{ text = "Settings", callback = function()
                UIManager:close(dialog)
                self:_open_settings()
            end }},
            {{ text = "Clock details", callback = function()
                UIManager:close(dialog)
                self:_show_details()
            end }},
            {{ text = "Diagnostics", callback = function()
                UIManager:close(dialog)
                self:_note(self:_health_text())
            end }},
            {{ text = "Test connection", callback = function()
                UIManager:close(dialog)
                self:_test_connection()
            end }},
        },
    }
    UIManager:show(dialog)
end

function BoardWidget:onCloseWidget()
    if self._closed then
        return
    end
    self._closed = true
    self:_restore_light()
    self:_cancel_quotes()
    self:_cancel_weather()
    if self._weather_timer then
        UIManager:unschedule(self._weather_timer)
    end
    if self._clock then
        self._clock:stop()
    end
    self:_release_standby()
    if self._hold then
        self._hold:release()
    end
    self:_release_keepalive()
end

function BoardWidget:_hold_standby()
    if not self._standby_held and UIManager.preventStandby then
        UIManager:preventStandby()
        self._standby_held = true
    end
    if self._autosuspend_held then
        return
    end
    local ok, PluginShare = pcall(require, "pluginshare")
    if not ok or not PluginShare then
        return
    end
    self._autosuspend_prev = PluginShare.pause_auto_suspend and true or false
    PluginShare.pause_auto_suspend = true
    self._autosuspend_held = true
end

function BoardWidget:_release_standby()
    if self._standby_held and UIManager.allowStandby then
        UIManager:allowStandby()
    end
    self._standby_held = false
    self._standby_released_for_suspend = false
    if not self._autosuspend_held then
        return
    end
    local ok, PluginShare = pcall(require, "pluginshare")
    if ok and PluginShare then
        PluginShare.pause_auto_suspend = self._autosuspend_prev and true or false
    end
    self._autosuspend_held = false
    self._autosuspend_prev = nil
end

-- KOReader bug koreader/koreader#16194: with powerd's preventScreenSaver set,
-- AutoSuspend's Kindle t1 task keeps rescheduling itself with a negative delay
-- once the suspend timeout has passed, polling powerd over lipc in a tight loop
-- (busy dbus-daemon/powerd/reader.lua, fast drain, late timers).
-- pause_auto_suspend does not cover that task. AutoSuspend:_schedule_kindle()
-- returns early, without rescheduling, while PluginShare.keepalive is set; that
-- is the flag the bundled Keep alive plugin sets, so set it while we hold the
-- device awake.
function BoardWidget:_hold_keepalive()
    if self._keepalive_held then
        return
    end
    local ok, PluginShare = pcall(require, "pluginshare")
    if not ok or not PluginShare then
        return
    end
    self._keepalive_prev = PluginShare.keepalive and true or false
    PluginShare.keepalive = true
    self._keepalive_held = true
end

function BoardWidget:_release_keepalive()
    if not self._keepalive_held then
        return
    end
    self._keepalive_held = false
    local prev = self._keepalive_prev
    self._keepalive_prev = nil
    if prev then
        return
    end
    local is_kindle = Device.isKindle and Device:isKindle()
    -- If powerd still has preventScreenSaver set (it was already set before the
    -- board opened, so we did not change it), leave keepalive on so AutoSuspend
    -- does not start spinning again.
    if is_kindle and Awake.kindle_get_screensaver() ~= "0" then
        return
    end
    local ok, PluginShare = pcall(require, "pluginshare")
    if not ok or not PluginShare then
        return
    end
    PluginShare.keepalive = false
    -- The t1 task stopped rescheduling itself while keepalive was set; start it again.
    local autosuspend = self.ui and self.ui.autosuspend
    if is_kindle and autosuspend and autosuspend._unschedule_kindle and autosuspend._start_kindle then
        pcall(function()
            autosuspend:_unschedule_kindle()
            autosuspend:_start_kindle()
        end)
    end
end

function BoardWidget:_poke_kindle_t1()
    -- Disabled Nov 17, 2026: calling powerd through KOReader's in-process lipc
    -- handle every minute could wedge that handle in a busy loop with
    -- dbus-daemon and powerd after a fresh boot (about 9%/hour drain, ticks
    -- hours late). preventScreenSaver=1 (awake.lua) already keeps it awake.
    if true then
        return
    end
    if not (Device.isKindle and Device:isKindle()) then
        return
    end
    local ok, powerd = pcall(function()
        return Device:getPowerDevice()
    end)
    if ok and powerd and powerd.resetT1Timeout then
        pcall(function()
            powerd:resetT1Timeout()
        end)
    end
end

function BoardWidget:onSuspend()
    if self._closed or not self._standby_held then
        return
    end
    if UIManager.allowStandby then
        UIManager:allowStandby()
    end
    self._standby_held = false
    self._standby_released_for_suspend = true
end

function BoardWidget:onResume()
    if self._closed or not self._clock then
        return
    end
    if self._standby_released_for_suspend then
        self._standby_released_for_suspend = false
        self:_hold_standby()
    end
    self:_poke_kindle_t1()
    -- Suspend pauses KOReader's timer clock while the wall clock keeps going.
    -- Read os.time() now and paint it, instead of waiting out the old delay.
    self._clock:refresh(true)
end

return BoardWidget
