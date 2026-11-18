-- Kindle Dashboard, a KOReader plugin.
-- Loaded from koreader/plugins/kindledashboard.koplugin. It does not open itself.

local BoardWidget = require("boardwidget")
local Placeholders = require("placeholders")
local Settings = require("settings")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")

local auto_opened = false

local CentralBoard = WidgetContainer:extend{
    name = "centralboard",
    is_doc_only = false,
}

function CentralBoard:_wants_open_on_start()
    if self.settings_text then
        return Settings.load(self.settings_text).open_on_start == true
    end
    local ok, DataStorage = pcall(require, "datastorage")
    if not ok or not DataStorage.getSettingsDir then
        return false
    end
    local dir_ok, dir = pcall(function()
        return DataStorage:getSettingsDir()
    end)
    if not dir_ok or type(dir) ~= "string" or dir == "" then
        return false
    end
    local path = dir .. "/kindledashboard.lua"
    Settings.adopt_file(path, dir .. "/centralboard.lua")
    local handle = io.open(path, "r")
    local text = handle and handle:read("*a") or nil
    if handle then handle:close() end
    return Settings.load(text).open_on_start == true
end

function CentralBoard:_maybe_open()
    if auto_opened or not self:_wants_open_on_start() then
        return
    end
    auto_opened = true
    if UIManager.nextTick then
        UIManager:nextTick(function()
            self:openBoard()
        end)
    end
end

function CentralBoard:init()
    if self.ui and self.ui.menu then
        self.ui.menu:registerToMainMenu(self)
    end
    self:_maybe_open()
end

function CentralBoard:addToMainMenu(menu_items)
    menu_items.centralboard = {
        text = _(Placeholders.menu_name),
        sorting_hint = "more_tools",
        callback = function()
            self:openBoard()
        end,
        hold_callback = function()
            self:openBoard()
            if self._board and self._board._open_settings then
                self._board:_open_settings()
            end
        end,
    }
end

function CentralBoard:openBoard()
    if self._board and not self._board:isClosed() then
        return
    end
    self._board = BoardWidget:new{
        ui = self.ui,
        now = self.now,
        preview_weather = self.preview_weather,
        settings_text = self.settings_text,
        network_online = self.network_online,
        weather_runner = self.weather_runner,
        geocode_runner = self.geocode_runner,
        log_path = self.log_path,
        power_device = self.power_device,
    }
    UIManager:show(self._board, "flashui")
end

return CentralBoard
