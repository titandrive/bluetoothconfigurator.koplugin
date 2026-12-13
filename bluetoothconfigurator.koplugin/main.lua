local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")
local Device = require("device")
local DataStorage = require("datastorage")
local LuaSettings = require("luasettings")
local logger = require("logger")

local PLUGIN_VERSION = "2.2.4"
local GITHUB_REPO    = "titandrive/bluetoothconfigurator.koplugin"
local SETTINGS_FILE  = DataStorage:getSettingsDir() .. "/bluetoothconfigurator.lua"


local BluetoothTurner = InputContainer:extend{
    name = "bluetoothconfigurator",
    is_doc_only = false,
}

local Dispatcher
local function getDispatcher()
    if not Dispatcher then
        Dispatcher = require("dispatcher")
    end
    return Dispatcher
end

local LEGACY_DISPATCHER_ACTIONS = {
    next_page               = { page_jmp = 1 },
    prev_page               = { page_jmp = -1 },
    next_chapter            = { next_chapter = true },
    prev_chapter            = { prev_chapter = true },
    first_page              = { first_page = true },
    last_page               = { last_page = true },
    go_to                   = { go_to = true },
    skim                    = { skim = true },
    random_page             = { random_page = true },
    back                    = { back = true },
    prev_location           = { previous_location = true },
    next_location           = { next_location = true },
    add_location            = { add_location_to_history = true },
    clear_location_history  = { clear_location_history = true },
    pin_page                = { pin_current_page = true },
    go_to_pinned            = { go_to_pinned_page = true },
    toggle_bookmark         = { toggle_bookmark = true },
    bookmarks               = { bookmarks = true },
    bookmark_browser        = { bookmark_browser = true },
    bookmark_search         = { bookmark_search = true },
    prev_bookmark           = { prev_bookmark = true },
    next_bookmark           = { next_bookmark = true },
    first_bookmark          = { first_bookmark = true },
    last_bookmark           = { last_bookmark = true },
    latest_bookmark         = { latest_bookmark = true },
    night_mode              = { night_mode = true },
    font_increase           = { increase_font = 1 },
    font_decrease           = { decrease_font = 1 },
    frontlight              = { show_frontlight_dialog = true },
    toggle_frontlight       = { toggle_frontlight = true },
    increase_frontlight     = { increase_frontlight = 1 },
    decrease_frontlight     = { decrease_frontlight = 1 },
    toggle_status_bar       = { toggle_status_bar = true },
    toggle_chapter_progress = { toggle_chapter_progress_bar = true },
    full_refresh            = { full_refresh = true },
    toc                     = { toc = true },
    book_map                = { book_map = true },
    page_browser            = { page_browser = true },
    show_menu               = { show_menu = true },
    menu_search             = { menu_search = true },
    show_config_menu        = { show_config_menu = true },
    fulltext_search         = { fulltext_search = true },
    fulltext_search_results = { fulltext_search_findall_results = true },
    book_status             = { book_status = true },
    book_info               = { book_info = true },
    book_description        = { book_description = true },
    book_cover              = { book_cover = true },
    translate_page          = { translate_page = true },
    toggle_style_tweaks     = { toggle_style_tweaks = true },
    cycle_highlight_action  = { cycle_highlight_action = true },
    cycle_highlight_style   = { cycle_highlight_style = true },
    toggle_page_turn_dir    = { toggle_inverse_reading_order = true },
    flush_settings          = { flush_settings = true },
    export_annotations      = { export_annotations = true },
    screenshot              = { screenshot = true },
    filemanager             = { filemanager = true },
    history                 = { history = true },
    history_search          = { history_search = true },
    favorites               = { favorites = true },
    collections             = { collections = true },
    collections_search      = { collections_search = true },
    open_previous           = { open_previous_document = true },
    open_next_in_folder     = { open_next_document_in_folder = true },
    open_prev_in_folder     = { open_previous_document_in_folder = true },
    notebook_file           = { notebook_file = true },
    dictionary_lookup       = { dictionary_lookup = true },
    wikipedia_lookup        = { wikipedia_lookup = true },
    wifi_toggle             = { toggle_wifi = true },
    toggle_rotation         = { toggle_rotation = true },
    invert_rotation         = { invert_rotation = true },
    rotate_cw               = { iterate_rotation = true },
    rotate_ccw              = { iterate_rotation_ccw = true },
    suspend                 = { suspend = true },
    none                    = {},
}

local function copyTable(t)
    local copy = {}
    for k, v in pairs(t or {}) do
        copy[k] = type(v) == "table" and copyTable(v) or v
    end
    return copy
end

local function legacyActionToDispatcher(action_id)
    return copyTable(LEGACY_DISPATCHER_ACTIONS[action_id] or {})
end

local function normalizeBinding(binding)
    local changed = false
    if not binding.actions then
        binding.actions = legacyActionToDispatcher(binding.action)
        changed = true
    end
    if binding.action ~= nil then
        binding.action = nil
        changed = true
    end
    return changed
end

local function executeBinding(binding)
    if binding.actions then
        local dispatcher = getDispatcher()
        dispatcher:init()
        dispatcher:execute(binding.actions)
    end
end

-- Curated shortcuts for the actions a page-turner button is most likely to be
-- bound to, surfaced as their own category at the top of the action picker
-- instead of making people hunt through General/Device/Reader for them.
local READER_COMMON_ACTIONS = {
    { text = "Next Page",           actions = { page_jmp = 1 } },
    { text = "Previous Page",       actions = { page_jmp = -1 } },
    { text = "Next Chapter",        actions = { next_chapter = true } },
    { text = "Previous Chapter",    actions = { prev_chapter = true } },
    { text = "Toggle Bookmark",     actions = { toggle_bookmark = true } },
    { text = "Toggle Night Mode",   actions = { night_mode = true } },
    { text = "Table of Contents",   actions = { toc = true } },
    { text = "Back",                actions = { back = true } },
    { text = "Toggle Frontlight",   actions = { toggle_frontlight = true } },
    { text = "Show Menu",           actions = { show_menu = true } },
}

local FILE_MANAGER_COMMON_ACTIONS = {
    { text = "Back",                actions = { back = true } },
    { text = "Show Menu",           actions = { show_menu = true } },
    { text = "File Browser",        actions = { filemanager = true } },
    { text = "History",             actions = { history = true } },
    { text = "Search History",      actions = { history_search = true } },
    { text = "Favorites",           actions = { favorites = true } },
    { text = "Collections",         actions = { collections = true } },
    { text = "Search Collections",  actions = { collections_search = true } },
    { text = "Open Previous Book",  actions = { open_previous_document = true } },
    { text = "Toggle Night Mode",   actions = { night_mode = true } },
}

local CONTEXTS = {
    reader = {
        label = "Reader",
        setting = "bt_configurator_bindings_reader",
        file_setting = "bindings_reader",
        legacy_setting = "bt_configurator_bindings",
        common_actions = READER_COMMON_ACTIONS,
        default_bindings = {
            { keycode = 85, actions = { page_jmp = 1 } },
            { keycode = 87, actions = { page_jmp = -1 } },
            { keycode = 88, actions = { night_mode = true } },
        },
    },
    filemanager = {
        label = "File Manager",
        setting = "bt_configurator_bindings_filemanager",
        file_setting = "bindings_filemanager",
        common_actions = FILE_MANAGER_COMMON_ACTIONS,
        default_bindings = {},
    },
}

local function sameActions(a, b)
    if a == nil or b == nil then return a == b end
    for k, v in pairs(a) do
        if b[k] ~= v then return false end
    end
    for k, v in pairs(b) do
        if a[k] ~= v then return false end
    end
    return true
end

local function containsActions(actions, subset)
    if actions == nil or subset == nil then return false end
    for k, v in pairs(subset) do
        if actions[k] ~= v then return false end
    end
    return true
end

local function removeActions(actions, subset)
    if actions == nil or subset == nil then return end
    for k, _ in pairs(subset) do
        actions[k] = nil
    end
    if actions.settings and actions.settings.order then
        local filtered_order = {}
        for _, item in ipairs(actions.settings.order) do
            if subset[item] == nil then
                filtered_order[#filtered_order + 1] = item
            end
        end
        actions.settings.order = #filtered_order > 0 and filtered_order or nil
    end
end

local function keepOnlyAction(actions, item)
    if actions == nil or item == nil then return end
    for k, _ in pairs(actions) do
        if k ~= item and k ~= "settings" then
            actions[k] = nil
        end
    end
    if actions.settings then
        actions.settings.order = nil
        actions.settings.execute_one_by_one = nil
    end
end

local function changedActionKey(before, after, fallback_key)
    if fallback_key then return fallback_key end
    for k, v in pairs(after or {}) do
        if k ~= "settings" and (before == nil or before[k] ~= v) then
            return k
        end
    end
    for k, _ in pairs(before or {}) do
        if k ~= "settings" and (after == nil or after[k] == nil) then
            return k
        end
    end
end

local function actionLabel(binding, common_actions)
    if binding.actions then
        for _, common in ipairs(common_actions or READER_COMMON_ACTIONS) do
            if sameActions(binding.actions, common.actions) then
                return common.text
            end
        end
        local dispatcher = getDispatcher()
        dispatcher:init()
        return dispatcher:menuTextFunc(binding.actions)
    end
    return "Nothing"
end

local SLOT = "BTurner_"
local Detector
local bt_settings
local timing_options = {
    { key = "long_press_ms", label = "Long Press Duration", default = 500, min = 200, max = 1500, step = 50 },
    { key = "double_click_ms", label = "Double Click Interval", default = 300, min = 100, max = 600, step = 25 },
}
local gestures = {
    { field = "actions", label = "Single Click" },
    { field = "long_press_actions", label = "Long Press" },
    { field = "double_click_actions", label = "Double Click" },
}

local function getSettings()
    if not bt_settings then
        bt_settings = LuaSettings:open(SETTINGS_FILE)
    end
    return bt_settings
end

local function timingValue(opt, value)
    value = tonumber(value)
    if not (value and value >= opt.min and value <= opt.max) then return opt.default end
    return opt.min + math.floor((value - opt.min) / opt.step + 0.5) * opt.step
end

local function getTiming()
    local timing = {}
    for _, opt in ipairs(timing_options) do
        timing[opt.key] = timingValue(opt, getSettings():readSetting(opt.key))
    end
    return timing
end

local function copyBindings(bindings)
    local copy = {}
    for _, b in ipairs(bindings or {}) do
        copy[#copy + 1] = {
            keycode = b.keycode,
            actions = copyTable(b.actions),
            long_press_actions = b.long_press_actions and copyTable(b.long_press_actions),
            double_click_actions = b.double_click_actions and copyTable(b.double_click_actions),
            scope = b.scope,
            device = b.device and copyTable(b.device) or nil,
        }
    end
    return copy
end

-- ── Which device a button belongs to ─────────────────────────────────
-- A button set up from a page turner or gamepad works from every page turner or gamepad (scope
-- "controllers"), so several turners share one set of bindings. A button set up from a device that
-- presents itself as a full keyboard (a controller in keyboard mode sends letter keys) is tied to that
-- one device (scope "device"), so the same letter from a real keyboard still types. Bindings made
-- before devices were recorded (no scope) keep working from any device.

-- Bound buttons reach KOReader as these codes (one per slot) when routed by device.
local ROUTED_BASE = 10000
-- android.view.InputDevice.KEYBOARD_TYPE_ALPHABETIC
local KEYBOARD_TYPE_ALPHABETIC = 2

local function isFullKeyboard(info)
    return info ~= nil and info.keyboard_type == KEYBOARD_TYPE_ALPHABETIC
end

local function sameDevice(recorded, info)
    return recorded ~= nil and info ~= nil
        and recorded.name == info.name
        and tonumber(recorded.vendor_id) == tonumber(info.vendor_id)
        and tonumber(recorded.product_id) == tonumber(info.product_id)
end

--- Record where a newly set-up button came from (see above).
local function setBindingDevice(binding, info)
    if info == nil then
        -- device unknown: keep the old behaviour, any device
        binding.scope, binding.device = nil, nil
    elseif isFullKeyboard(info) then
        binding.scope = "device"
        binding.device = { name = info.name, vendor_id = info.vendor_id, product_id = info.product_id }
    else
        binding.scope, binding.device = "controllers", nil
    end
end

--- Does a press of a bound key from this device fire the binding?
local function bindingMatches(binding, info)
    if binding.scope == "device" then return sameDevice(binding.device, info) end
    if binding.scope == "controllers" then return info ~= nil and not isFullKeyboard(info) end
    return true
end

local function saveBindingsToFile(context, bindings)
    local cfg = CONTEXTS[context] or CONTEXTS.reader
    local settings = getSettings()
    settings:saveSetting(cfg.file_setting, bindings)
    settings:flush()
end

local function migrateSettings()
    local settings = getSettings()
    local migrated = false

    for context, cfg in pairs(CONTEXTS) do
        if not settings:readSetting(cfg.file_setting) then
            local saved = G_reader_settings:readSetting(cfg.setting)
            if not saved and cfg.legacy_setting then
                saved = G_reader_settings:readSetting(cfg.legacy_setting)
            end
            if saved then
                settings:saveSetting(cfg.file_setting, saved)
                migrated = true
            end
        end
        if context == "reader" and G_reader_settings:readSetting("bt_configurator_dpad_cleaned") then
            settings:saveSetting("dpad_cleaned", true)
            migrated = true
        end
    end

    if migrated then
        settings:flush()
    end
end

local function loadBindings(context)
    local cfg = CONTEXTS[context] or CONTEXTS.reader
    local settings = getSettings()
    local saved = settings:readSetting(cfg.file_setting)

    if saved then
        -- One-time cleanup: remove D-pad rows that were auto-added in a previous version
        if context == "reader"
                and not settings:readSetting("dpad_cleaned")
                and not G_reader_settings:readSetting("bt_configurator_dpad_cleaned") then
            local cleaned = {}
            for _, b in ipairs(saved) do
                if not (b.keycode and b.keycode >= 19 and b.keycode <= 22) then
                    cleaned[#cleaned + 1] = b
                end
            end
            G_reader_settings:saveSetting("bt_configurator_dpad_cleaned", true)
            for _, b in ipairs(cleaned) do
                normalizeBinding(b)
            end
            settings:saveSetting(cfg.file_setting, cleaned)
            settings:saveSetting("dpad_cleaned", true)
            settings:flush()
            return cleaned
        end
        local changed = false
        for _, b in ipairs(saved) do
            changed = normalizeBinding(b) or changed
        end
        if changed then
            settings:saveSetting(cfg.file_setting, saved)
            settings:flush()
        end
        return saved
    end
    return copyBindings(cfg.default_bindings)
end

local function saveBindings(context, bindings)
    saveBindingsToFile(context, bindings)
end

local function getCurrentContext(plugin)
    return plugin.ui and plugin.ui.document and "reader" or "filemanager"
end

local function setActiveContext(plugin, context)
    plugin._active_context = context
    BluetoothTurner._runtime_context = context
end

local function isPluginContextActive(plugin)
    return plugin._active_context == nil
        or BluetoothTurner._runtime_context == nil
        or plugin._active_context == BluetoothTurner._runtime_context
end

local function ensureKeyEvents(plugin)
    plugin.key_events = plugin.key_events or {}
    for i = 1, 16 do
        local name = SLOT .. i
        plugin.key_events[name] = { { name } }
    end
end

local function ensureFileManagerSendEventHook(plugin)
    if UIManager._bt_configurator_original_sendEvent then return end

    UIManager._bt_configurator_original_sendEvent = UIManager.sendEvent
    UIManager.sendEvent = function(manager, event)
        local key = event and event.args and event.args[1]
        if BluetoothTurner._runtime_context == "filemanager"
                and plugin._active_context == "filemanager"
                and event
                and (event.handler == "onKeyPress" or event.handler == "onKeyRepeat")
                and key then
            local active_bindings = plugin._bindings_by_context.filemanager or {}
            for slot, binding in ipairs(active_bindings) do
                local name = SLOT .. slot
                if binding.keycode and key:match({ name }) then
                    executeBinding(binding)
                    return
                end
            end
        end
        return manager:_bt_configurator_original_sendEvent(event)
    end
end

-- Only one Android input backend is active across Reader and File Manager.
local active_detector
local generation = 0
local function cancelGestures()
    generation = generation + 1
    if active_detector then active_detector:reset() end
end

local function applyBindings(plugin)
    if not isPluginContextActive(plugin) then return end
    cancelGestures()

    local bindings = plugin._bindings_by_context[plugin._active_context] or {}
    ensureKeyEvents(plugin)
    if plugin._active_context == "filemanager" then
        ensureFileManagerSendEventHook(plugin)
    end

    local to_clear = {}
    for code, name in pairs(Device.input.event_map) do
        if type(name) == "string" and name:sub(1, #SLOT) == SLOT then
            to_clear[#to_clear + 1] = code
        end
    end
    for _, code in ipairs(to_clear) do
        Device.input.event_map[code] = nil
    end

    local input = Device.input.input
    if type(input) == "table" and input.supports_routing then
        -- Each bound key is sent as its slot's own code only from a matching device; from any other
        -- device it stays the ordinary key it is.
        local by_code, timed = {}, {}
        for i, binding in ipairs(bindings) do
            if binding.keycode then
                Device.input.event_map[ROUTED_BASE + i] = SLOT .. i
                by_code[binding.keycode] = by_code[binding.keycode] or {}
                table.insert(by_code[binding.keycode], i)
                timed[i] = Detector.hasActions(binding.long_press_actions)
                    or Detector.hasActions(binding.double_click_actions)
            end
        end
        local detector = Detector.new(getTiming(), UIManager, input.nowMs, function(actions)
            -- Never run Dispatcher inside Android's native event drain.
            local token = generation
            UIManager:scheduleIn(0, function()
                if token ~= generation or Device.input._key_ev_handler then return end
                -- Consumed buttons only send SYN_REPORT, so KOReader doesn't
                -- otherwise count them as activity for idle timers.
                if UIManager.event_hook then UIManager.event_hook:execute("InputEvent") end
                executeBinding({ actions = actions })
            end)
        end)
        active_detector = detector
        input.cancel_gestures = cancelGestures
        input.route_key = function(code, info, id, down, time, repeat_count, canceled)
            local slots = by_code[code]
            if not slots then return code end
            -- the most specific binding wins: this device, then controllers, then any device
            for _, scope in ipairs({ "device", "controllers", false }) do
                for _, i in ipairs(slots) do
                    local binding = bindings[i]
                    if (binding.scope or false) == scope and bindingMatches(binding, info) then
                        if timed[i] then
                            -- Input:inhibitInput saves the ordinary key handler
                            -- while KOReader is discarding non-power input.
                            if Device.input._key_ev_handler then
                                cancelGestures()
                            elseif not down or repeat_count == 0 then
                                detector:event(id, binding, down, time, canceled)
                            end
                            return false
                        end
                        return ROUTED_BASE + i
                    end
                end
            end
            return code
        end
        return
    end

    for i, binding in ipairs(bindings) do
        if binding.keycode then
            Device.input.event_map[binding.keycode] = SLOT .. i
        end
    end
end

for i = 1, 16 do
    local slot = i
    BluetoothTurner["on" .. SLOT .. slot] = function(self)
        local bindings = self._bindings_by_context[self._active_context] or {}
        local binding = bindings[slot]
        if binding then executeBinding(binding) end
        return true
    end
end

local KEY_NAMES = {
    [19]  = "D-Pad Up",   [20]  = "D-Pad Down", [21] = "D-Pad Left",
    [22]  = "D-Pad Right",[23]  = "D-Pad Center",
    [85]  = "Play/Pause", [86]  = "Pause",       [87] = "Next Track",
    [88]  = "Prev Track", [89]  = "Rewind",       [90] = "Fast Fwd",
    [91]  = "Mute",       [92]  = "Page Up",      [93] = "Page Down",
    [96]  = "Button A",   [97]  = "Button B",     [99] = "Button X",
    [100] = "Button Y",   [102] = "L1",           [103] = "R1",
    [104] = "L2",           [105] = "R2",
}

local function keycodeLabel(code)
    if not code then return "Tap to set..." end
    local name = KEY_NAMES[code]
    return name and (name .. " (" .. code .. ")") or ("Key " .. code)
end

-- A button tied to one keyboard-mode device also names that device, since the same key from another
-- device does something else.
local function bindingLabel(binding)
    local label = keycodeLabel(binding.keycode)
    if binding.keycode and binding.scope == "device" and binding.device and binding.device.name then
        local name = binding.device.name
        if #name > 16 then name = name:sub(1, 15) .. "…" end
        label = label .. " · " .. name
    end
    return label
end

function BluetoothTurner:init()
    Detector = Detector or dofile(self.path .. "/gesture_detector.lua")
    pcall(function()
        if Device:isAndroid() then
            local patched = dofile(self.path .. "/input_android_patched.lua")
            Device.input.input = patched
        end
    end)
    setActiveContext(self, getCurrentContext(self))
    migrateSettings()
    self._bindings_by_context = {
        reader = loadBindings("reader"),
        filemanager = loadBindings("filemanager"),
    }
    applyBindings(self)
    if self.ui and self.ui.registerPostInitCallback then
        self.ui:registerPostInitCallback(function()
            if BluetoothTurner._runtime_context ~= "reader" then
                setActiveContext(self, "filemanager")
            end
            applyBindings(self)
        end)
    end
    UIManager:scheduleIn(0.1, function()
        if self.ui and not self.ui.document then
            if BluetoothTurner._runtime_context ~= "reader" then
                setActiveContext(self, "filemanager")
            end
            applyBindings(self)
        end
    end)
    self:onDispatcherRegisterActions()
    self.ui.menu:registerToMainMenu(self)
end

function BluetoothTurner:onReaderReady()
    setActiveContext(self, "reader")
    applyBindings(self)
    self:backgroundUpdateCheck()
end

function BluetoothTurner:onCloseDocument()
    setActiveContext(self, "filemanager")
    applyBindings(self)
end

function BluetoothTurner:onSuspend()
    cancelGestures()
end

function BluetoothTurner:onResume()
    local context = getCurrentContext(self)
    if not (context == "filemanager" and BluetoothTurner._runtime_context == "reader") then
        setActiveContext(self, context)
    end
    applyBindings(self)
    self:backgroundUpdateCheck()
end

local function bluetooth_updater()
    return require("bluetooth_updater")
end

function BluetoothTurner:backgroundUpdateCheck()
    if G_reader_settings:isFalse("bt_configurator_auto_update") then return end
    bluetooth_updater().checkBackground(function(ver)
        local Notification = require("ui/widget/notification")
        Notification:notify("Bluetooth Configurator update available: v" .. ver,
            Notification.SOURCE_ALWAYS_SHOW)
    end)
end

function BluetoothTurner:addToMainMenu(menu_items)
    menu_items.bluetooth_configurator = {
        sorting_hint = "tools",
        text = "Bluetooth Configurator",
        callback = function() self:showSettings() end,
    }
end

function BluetoothTurner:onDispatcherRegisterActions()
    local dispatcher = getDispatcher()
    dispatcher:registerAction("bluetooth_configurator_open", {
        category = "none",
        event = "BluetoothConfiguratorOpen",
        title = "Open Bluetooth Configurator",
        general = true,
    })
end

function BluetoothTurner:onBluetoothConfiguratorOpen()
    self:showSettings()
    return true
end

function BluetoothTurner:showInputDiagnostics()
    local InfoMessage = require("ui/widget/infomessage")
    local Notification = require("ui/widget/notification")
    local TextViewer = require("ui/widget/textviewer")
    local input = Device.input.input

    if not input or not input.supports_input_debug then
        UIManager:show(InfoMessage:new{
            text = "Input diagnostics are unavailable because the Bluetooth Configurator input backend did not load. Restart KOReader and try again.",
        })
        return
    end

    local events = {}
    local devices = {}
    local last_signature
    local viewer
    local active = true
    local refresh_scheduled = false

    local function formatSource(source)
        return string.format("0x%08X", source or 0)
    end

    local axis_names = {
        [0] = "X", [1] = "Y", [2] = "PRESSURE", [3] = "SIZE",
        [4] = "TOUCH_MAJOR", [5] = "TOUCH_MINOR", [6] = "TOOL_MAJOR",
        [7] = "TOOL_MINOR", [8] = "ORIENTATION", [9] = "VSCROLL",
        [10] = "HSCROLL", [11] = "Z", [12] = "RX", [13] = "RY",
        [14] = "RZ", [15] = "HAT_X", [16] = "HAT_Y",
        [17] = "LTRIGGER", [18] = "RTRIGGER", [19] = "THROTTLE",
        [20] = "RUDDER", [21] = "WHEEL", [22] = "GAS", [23] = "BRAKE",
        [24] = "DISTANCE", [25] = "TILT", [26] = "SCROLL",
        [27] = "RELATIVE_X", [28] = "RELATIVE_Y",
    }
    for axis = 32, 47 do
        axis_names[axis] = "GENERIC_" .. (axis - 31)
    end

    local function buildReport()
        local report = "Plugin version: " .. PLUGIN_VERSION
            .. "\nStatus: LISTENING (" .. #events .. " event samples)\n\n"
            .. "CONTROLLER / DEVICE\n"
        local device_lines = {}
        for _, info in pairs(devices) do
            device_lines[#device_lines + 1] = string.format(
                "Device %d: %s\nVendor/Product: %d (0x%04X) / %d (0x%04X)\n"
                    .. "Descriptor: %s\nSources: %s  Keyboard type: %d  Virtual: %s",
                info.id or -1,
                info.name or "unknown",
                info.vendor_id or 0, info.vendor_id or 0,
                info.product_id or 0, info.product_id or 0,
                info.descriptor or "unknown",
                formatSource(info.sources),
                info.keyboard_type or 0,
                info.is_virtual and "yes" or "no")
        end
        if #device_lines == 0 then
            report = report .. "Waiting for the first controller event...\n"
        else
            table.sort(device_lines)
            report = report .. table.concat(device_lines, "\n\n") .. "\n"
        end
        report = report .. "\nBUTTON / AXIS EVENTS\n"
        if #events == 0 then
            return report .. "Waiting for controller input..."
        end
        return report .. table.concat(events, "\n\n")
    end

    local function stopDiagnostics(return_to_settings)
        if not active then return end
        active = false
        input.debug_callback = nil
        if viewer then UIManager:close(viewer) end
        if return_to_settings then self:showInfoPanel() end
    end

    local function scheduleRefresh()
        if refresh_scheduled or not active then return end
        refresh_scheduled = true
        UIManager:scheduleIn(0, function()
            refresh_scheduled = false
            if active and viewer then
                viewer.text = buildReport()
                viewer:reinit()
                UIManager:setDirty(viewer, "full")
            end
        end)
    end

    local action_names = { [0] = "DOWN", [1] = "UP", [2] = "MOVE", [3] = "CANCEL" }
    cancelGestures()
    input.debug_callback = function(event)
        if event.device_info then
            devices[event.device_info.id or event.device_id or -1] = event.device_info
        end
        local line
        if event.kind == "key" then
            line = string.format(
                "KEY %-4s  keycode=%d  scan=%d\nsource=%s  device=%d  repeat=%d",
                action_names[event.action] or tostring(event.action),
                event.keycode or -1,
                event.scancode or -1,
                formatSource(event.source),
                event.device_id or -1,
                event.repeat_count or 0)
        elseif event.kind == "motion" then
            local axes = {}
            for _, axis in ipairs(event.axes or {}) do
                axes[#axes + 1] = string.format("%d(%s)=%.3f",
                    axis.axis, axis_names[axis.axis] or "UNKNOWN", axis.value)
            end
            line = string.format(
                "MOTION %-6s  source=%s  device=%d\naxes: %s",
                action_names[event.action] or tostring(event.action),
                formatSource(event.source),
                event.device_id or -1,
                #axes > 0 and table.concat(axes, ", ") or "none")
        end

        -- Motion devices can send many identical samples. One copy contains
        -- everything needed for a support screenshot.
        if line and line ~= last_signature then
            last_signature = line
            events[#events + 1] = line
            if #events > 100 then table.remove(events, 1) end
            logger.info("BluetoothConfigurator diagnostic event:", line:gsub("\n", " | "))
            scheduleRefresh()
        end
    end

    viewer = TextViewer:new{
        title = "Controller Input Report",
        text = buildReport(),
        text_type = "code",
        show_menu = false,
        add_default_buttons = false,
        buttons_table = {
            {
                {
                    text = "Copy",
                    callback = function()
                        Device.input.setClipboardText(buildReport())
                        UIManager:show(Notification:new{
                            text = "Report copied to clipboard.",
                        })
                    end,
                },
                {
                    text = "Clear",
                    callback = function()
                        events = {}
                        devices = {}
                        last_signature = nil
                        scheduleRefresh()
                    end,
                },
            },
            {
                {
                    text = "Back",
                    callback = function() stopDiagnostics(true) end,
                },
                {
                    text = "Close",
                    callback = function() stopDiagnostics(false) end,
                },
            },
        },
    }
    local textViewerOnClose = viewer.onClose
    viewer.onClose = function(self_viewer)
        if active then
            active = false
            input.debug_callback = nil
        end
        return textViewerOnClose(self_viewer)
    end
    UIManager:show(viewer)
end

function BluetoothTurner:showInfoPanel()
    local TitleBar = require("ui/widget/titlebar")
    local ButtonTable = require("ui/widget/buttontable")
    local CenterContainer = require("ui/widget/container/centercontainer")
    local FrameContainer = require("ui/widget/container/framecontainer")
    local MovableContainer = require("ui/widget/container/movablecontainer")
    local VerticalGroup = require("ui/widget/verticalgroup")
    local InputContainer = require("ui/widget/container/inputcontainer")
    local GestureRange = require("ui/gesturerange")
    local Blitbuffer = require("ffi/blitbuffer")
    local Size = require("ui/size")
    local Geom = require("ui/geometry")

    local screen_w = Device.screen:getWidth()
    local screen_h = Device.screen:getHeight()
    local sw = screen_w - 2 * Size.border.window
    local sh = screen_h - 2 * Size.border.window
    local panel_w = sw - 2 * Size.padding.button
    local debug_button_w = math.floor(panel_w * 0.18)
    local back_button_w = panel_w - Size.line.medium - debug_button_w

    local panel

    local title_bar = TitleBar:new{
        width = panel_w,
        align = "center",
        with_bottom_line = true,
        title = "Bluetooth Configurator",
    }

    local button_table = ButtonTable:new{
        width = panel_w,
        buttons = {
            {{ text = "Version: " .. PLUGIN_VERSION, callback = function() end }},
            {{ text = "Check for Updates", callback = function() self:checkForUpdates() end }},
            {{ text = "Check for updates on wake: " .. (G_reader_settings:isFalse("bt_configurator_auto_update") and "Off" or "On"),
               callback = function()
                if G_reader_settings:isFalse("bt_configurator_auto_update") then
                    G_reader_settings:delSetting("bt_configurator_auto_update")
                else
                    G_reader_settings:saveSetting("bt_configurator_auto_update", false)
                end
                UIManager:close(panel)
                self:showInfoPanel()
            end }},
            {{ text = "GitHub Page",       callback = function()
                local url = "https://github.com/" .. GITHUB_REPO
                if Device:canOpenLink() then
                    Device:openLink(url)
                else
                    local InfoMessage = require("ui/widget/infomessage")
                    UIManager:show(InfoMessage:new{ text = url })
                end
            end }},
            {
                {
                    -- Font Awesome's bug/debug symbol.
                    text = "\xEF\x86\x88",
                    width = debug_button_w,
                    callback = function()
                        UIManager:close(panel)
                        self:showInputDiagnostics()
                    end,
                },
                {
                    text = "Back",
                    width = back_button_w,
                    callback = function()
                        UIManager:close(panel)
                        self:showSettings()
                    end,
                },
            },
        },
        zero_sep = false,
    }

    local frame = FrameContainer:new{
        radius = Size.radius.window,
        padding = 0,
        padding_top = 0,
        padding_bottom = 0,
        margin = 0,
        bordersize = Size.border.window,
        background = Blitbuffer.COLOR_WHITE,
        VerticalGroup:new{
            align = "left",
            title_bar,
            button_table,
        },
    }

    local movable = MovableContainer:new{ frame }

    panel = InputContainer:new{
        ges_events = {
            TapClose = {
                GestureRange:new{
                    ges = "tap",
                    range = Geom:new{ x = 0, y = 0, w = screen_w, h = sh },
                }
            }
        },
        CenterContainer:new{
            dimen = Geom:new{ x = 0, y = 0, w = screen_w, h = sh },
            movable,
        }
    }

    function panel:onTapClose(_, ges)
        if ges.pos:notIntersectWith(movable.dimen) then
            UIManager:close(self)
        end
        return true
    end

    UIManager:show(panel)
end

function BluetoothTurner:checkForUpdates()
    bluetooth_updater().check()
end

local function bindingSummary(binding, common)
    local label, count = nil, 0
    for _, gesture in ipairs(gestures) do
        local actions = binding[gesture.field]
        if Detector.hasActions(actions) then
            count = count + 1
            if not label then
                label = actionLabel({ actions = actions }, common)
                if gesture.field ~= "actions" then label = gesture.label .. ": " .. label end
            end
        end
    end
    if count > 1 then return label .. " +" .. (count - 1) end
    return label or "Nothing"
end

function BluetoothTurner:showSettings(page)
    local TitleBar = require("ui/widget/titlebar")
    local ButtonTable = require("ui/widget/buttontable")
    local CenterContainer = require("ui/widget/container/centercontainer")
    local FrameContainer = require("ui/widget/container/framecontainer")
    local MovableContainer = require("ui/widget/container/movablecontainer")
    local ScrollableContainer = require("ui/widget/container/scrollablecontainer")
    local VerticalGroup = require("ui/widget/verticalgroup")
    local InputContainer = require("ui/widget/container/inputcontainer")
    local GestureRange = require("ui/gesturerange")
    local Blitbuffer = require("ffi/blitbuffer")
    local Size = require("ui/size")
    local Geom = require("ui/geometry")
    local InfoMessage = require("ui/widget/infomessage")
    local Menu = require("ui/widget/menu")

    local screen_w = Device.screen:getWidth()
    local screen_h = Device.screen:getHeight()
    local sw = screen_w - 2 * Size.border.window
    local sh = screen_h - 2 * Size.border.window
    local sep_w = Size.line.medium
    local btn_w = sw - 2 * Size.padding.button
    local col_key = math.floor((btn_w - 2 * sep_w) * 0.44)
    local col_act = math.floor((btn_w - 2 * sep_w) * 0.44)
    local col_del = btn_w - 2 * sep_w - col_key - col_act
    setActiveContext(self, getCurrentContext(self))
    self._bindings_by_context.reader = loadBindings("reader")
    self._bindings_by_context.filemanager = loadBindings("filemanager")
    applyBindings(self)

    local edit_context = self._active_context or "filemanager"
    local context_cfg = CONTEXTS[edit_context] or CONTEXTS.reader
    local bindings = self._bindings_by_context[edit_context] or {}
    local common_actions = context_cfg.common_actions or READER_COMMON_ACTIONS

    local dialog

    local function refresh(next_page)
        UIManager:close(dialog)
        self:showSettings(next_page)
    end

    local function saveCurrentBindings()
        self._bindings_by_context[edit_context] = bindings
        saveBindings(edit_context, bindings)
    end

    local function showActionPicker(row_index, gesture)
        local dispatcher = getDispatcher()
        dispatcher:init()
        local picker_state = { updated = false }
        local binding = bindings[row_index]
        local picker_binding = { actions = copyTable(binding[gesture.field]) }
        local picker_title = gesture.label .. " · Select Action"
        local actions_before_select = nil

        local function saveGesture()
            binding[gesture.field] = copyTable(picker_binding.actions)
            saveCurrentBindings()
            applyBindings(self)
        end

        local item_table = {}
        dispatcher:addSubMenu(picker_state, item_table, picker_binding, "actions")

        -- Keep action categories relevant to the current context and omit
        -- Dispatcher's QuickMenu management rows.
        local function isExcludedCategory(text)
            if text == nil then return false end
            if edit_context ~= "filemanager" then return false end

            local lower_text = text:lower()
            return lower_text == "reader"
                or lower_text == "paging"
                or lower_text == "rolling"
                or lower_text == "document"
        end
        local filtered_item_table = {}
        for i, entry in ipairs(item_table) do
            if (i == 1 or entry.sub_item_table) and not isExcludedCategory(entry.text) then
                filtered_item_table[#filtered_item_table + 1] = entry
            end
        end
        item_table = filtered_item_table

        table.insert(item_table, 1, {
            text = "Clear Selected Action(s)",
            keep_menu_open = true,
            callback = function(touchmenu_instance)
                picker_binding.actions = {}
                picker_state.updated = true
                if touchmenu_instance then touchmenu_instance:updateItems() end
            end,
        })

        -- One-tap shortcuts for the actions people are most likely to bind a
        -- button to, so they don't have to hunt through General/Device/Reader
        -- (also covers page turning, which dispatcher only exposes as a single
        -- "Turn pages" action with a numeric arg requiring a value picker).
        local function makeCommonActionItem(common)
            return {
                text = common.text,
                checked_func = function()
                    return containsActions(picker_binding.actions, common.actions)
                end,
                callback = function(touchmenu_instance)
                    picker_binding.actions = copyTable(common.actions)
                    picker_state.updated = true
                    if touchmenu_instance then touchmenu_instance:updateItems() end
                end,
                hold_callback = function()
                    local actions = actions_before_select or picker_binding.actions or {}
                    picker_binding.actions = copyTable(actions)
                    if containsActions(actions, common.actions) then
                        removeActions(picker_binding.actions, common.actions)
                    else
                        for k, v in pairs(common.actions) do
                            picker_binding.actions[k] = v
                        end
                    end
                end,
            }
        end
        local common_sub_items = {}
        for _, common in ipairs(common_actions) do
            common_sub_items[#common_sub_items + 1] = makeCommonActionItem(common)
        end
        table.insert(item_table, 3, {
            text = "Common Actions",
            sub_item_table = common_sub_items,
        })

        -- Next/Previous Page also get a spot inside Reader, since that's where
        -- people familiar with dispatcher's own categories would look for them.
        if edit_context == "reader" then
            for _, entry in ipairs(item_table) do
                if entry.text == "Reader" and entry.sub_item_table then
                    table.insert(entry.sub_item_table, 1, makeCommonActionItem(READER_COMMON_ACTIONS[2]))
                    table.insert(entry.sub_item_table, 1, makeCommonActionItem(READER_COMMON_ACTIONS[1]))
                    break
                end
            end
        end

        -- The plain Menu widget (unlike TouchMenu) doesn't render checked_func
        -- at all, so nothing marked which category -- or which action inside
        -- it -- is currently selected. Surface it as a checkmark on the right.
        local function addCheckmark(entry)
            if entry.checked_func and entry.mandatory == nil and entry.mandatory_func == nil then
                entry.mandatory_func = function()
                    return entry.checked_func() and "✓" or ""
                end
            end
        end

        local flat_items = {}
        for _, entry in ipairs(item_table) do
            addCheckmark(entry)
            if entry.sub_item_table then
                for _, sub in ipairs(entry.sub_item_table) do
                    addCheckmark(sub)
                    flat_items[#flat_items + 1] = sub
                end
            end
        end

        local picker
        local function addBackItem(sub_item_table)
            if sub_item_table[1] and sub_item_table[1].bt_configurator_back_item then return end
            table.insert(sub_item_table, 1, {
                text = "← Back",
                keep_menu_open = true,
                bt_configurator_back_item = true,
                callback = function()
                    if #picker.item_table_stack > 0 then
                        local parent = table.remove(picker.item_table_stack)
                        picker:switchItemTable(parent.title or picker_title, parent)
                    end
                end,
            })
        end

        local function doSearch(query)
            query = query and query:lower() or ""
            if query == "" then
                picker:switchItemTable(picker_title, item_table)
                return
            end
            local results = {}
            for _, item in ipairs(flat_items) do
                local text = item.text or (item.text_func and item.text_func()) or ""
                if tostring(text):lower():find(query, 1, true) then
                    results[#results + 1] = item
                end
            end
            if #results == 0 then
                results = {{ text = "No actions found" }}
            end
            table.insert(results, 1, {
                text = "← Back to categories",
                keep_menu_open = true,
                callback = function() doSearch("") end,
            })
            picker:switchItemTable('Search: "' .. query .. '"', results)
        end

        picker = Menu:new{
            title = picker_title,
            item_table = item_table,
            width = screen_w,
            height = screen_h,
            is_popout = false,
            is_borderless = true,
            covers_fullscreen = true,
            title_bar_left_icon = "appbar.search",
        }
        -- Dispatcher's item callbacks are written for TouchMenu, which invokes
        -- callback(touchmenu_instance) and expands sub_item_table_func for
        -- variant pickers (e.g. "Set highlight action"). The plain Menu widget
        -- calls item.callback() with no argument and ignores sub_item_table_func
        -- entirely, so selecting most actions silently did nothing. Mirror
        -- TouchMenu:onMenuSelect's logic here instead.
        picker.onMenuSelect = function(self_menu, item)
            local sub_item_table = item.sub_item_table_func and item.sub_item_table_func() or item.sub_item_table
            if sub_item_table then
                for _, sub in ipairs(sub_item_table) do
                    addCheckmark(sub)
                end
                addBackItem(sub_item_table)
                self_menu.item_table.title = self_menu.title
                table.insert(self_menu.item_table_stack, self_menu.item_table)
                self_menu:switchItemTable(item.text, sub_item_table)
                return true
            end
            if item.callback then
                -- Dispatcher's own menus (Hotkeys/Gestures/Profiles) build a set
                -- of actions and require manually backing out to confirm. This
                -- plugin replaces the gesture's actions on tap (hold toggles, see
                -- onMenuHold below) and closes/saves as soon as a plain
                -- toggle/selection is made. If the callback opened its own
                -- dialog instead (e.g. a numeric value picker for "Turn
                -- pages"), the window stack grows -- leave this menu open
                -- underneath so the user can still back out after finishing there.
                if not item.keep_menu_open then
                    actions_before_select = copyTable(picker_binding.actions)
                end
                local stack_depth_before = #UIManager._window_stack
                item.callback(self_menu)
                if not item.keep_menu_open and item.key and #UIManager._window_stack == stack_depth_before then
                    if picker_binding.actions[item.key] == nil
                            and actions_before_select
                            and actions_before_select[item.key] ~= nil then
                        picker_binding.actions[item.key] = actions_before_select[item.key]
                    end
                end
                if not item.keep_menu_open and #UIManager._window_stack == stack_depth_before then
                    keepOnlyAction(picker_binding.actions,
                        changedActionKey(actions_before_select, picker_binding.actions, item.key))
                end
                if item.keep_menu_open or #UIManager._window_stack > stack_depth_before then
                    if item.checked_func or item.keep_menu_open then
                        self_menu:updateItems()
                    end
                else
                    self_menu:onClose()
                end
            end
            return true
        end
        picker.onMenuHold = function(self_menu, item)
            -- Long-press toggles this action in the current set: remove it if
            -- selected, add it if not. Tap remains replace-and-close.
            if item.callback and not (item.sub_item_table_func or item.sub_item_table) then
                local actions = actions_before_select or picker_binding.actions or {}
                picker_binding.actions = copyTable(actions)
                if item.hold_callback then
                    item.hold_callback(self_menu)
                else
                    item.callback(self_menu)
                end
                saveGesture()
                actions_before_select = nil
                picker_state.updated = false
                self_menu:updateItems()
            end
            return true
        end
        picker.onLeftButtonTap = function()
            local InputDialog = require("ui/widget/inputdialog")
            local search_dialog
            local function updateLiveSearch()
                if search_dialog then
                    doSearch(search_dialog:getInputText())
                end
            end
            search_dialog = InputDialog:new{
                title = "Search actions",
                input_hint = "Type to filter...",
                edited_callback = updateLiveSearch,
                buttons = {{
                    {
                        text = "Close",
                        callback = function() UIManager:close(search_dialog) end,
                    },
                    {
                        text = "Clear",
                        callback = function()
                            search_dialog:setInputText("", true, false)
                            doSearch("")
                        end,
                    },
                }},
            }
            function search_dialog:onTap(_, ges)
                if ges.pos:notIntersectWith(self.dialog_frame.dimen) then
                    UIManager:close(self)
                    return true
                end
                return InputDialog.onTap(self, nil, ges)
            end
            UIManager:show(search_dialog)
            search_dialog:onShowKeyboard()
            updateLiveSearch()
        end
        picker.onClose = function(self_menu)
            UIManager:close(picker)
            if picker_state.updated then
                saveGesture()
            end
            UIManager:scheduleIn(0, function()
                self:showSettings(row_index)
            end)
            return true
        end
        UIManager:show(picker)
    end

    local function startCapture(row_index)
        cancelGestures()
        local msg
        msg = InfoMessage:new{
            text = "Press a button on your Bluetooth device...",
            timeout = 10,
            dismiss_callback = function()
                if Device.input.input then
                    Device.input.input.capture_callback = nil
                end
            end,
        }
        UIManager:show(msg)
        if Device.input.input then
            Device.input.input.capture_callback = function(code, device_info)
                UIManager:close(msg)
                bindings[row_index].keycode = code
                setBindingDevice(bindings[row_index], device_info)
                saveCurrentBindings()
                applyBindings(self)
                self:showSettings(row_index)
            end
        end
    end

    local buttons = {}
    local title = "Bluetooth Configurator"
    local back = {{ text = "Back", callback = function() refresh() end }}
    if page == "timing" then
        title = "Gesture Timing"
        local timing = getTiming()
        for _, opt in ipairs(timing_options) do
            buttons[#buttons + 1] = {{
                text = opt.label .. " · " .. timing[opt.key] .. " ms",
                callback = function()
                    local SpinWidget = require("ui/widget/spinwidget")
                    UIManager:show(SpinWidget:new{
                        title_text = opt.label .. " (ms)",
                        value = timing[opt.key],
                        value_min = opt.min, value_max = opt.max, value_step = opt.step,
                        value_hold_step = 4 * opt.step,
                        default_value = opt.default,
                        callback = function(spin)
                            getSettings():saveSetting(opt.key, timingValue(opt, spin.value))
                            getSettings():flush()
                            refresh("timing")
                        end,
                    })
                end,
            }}
        end
        buttons[#buttons + 1] = {{
            text = "Reset to Defaults",
            callback = function()
                for _, opt in ipairs(timing_options) do
                    getSettings():saveSetting(opt.key, opt.default)
                end
                getSettings():flush()
                refresh("timing")
            end,
        }}
        buttons[#buttons + 1] = back
    elseif bindings[page] then
        local binding = bindings[page]
        title = bindingLabel(binding)
        for _, gesture in ipairs(gestures) do
            local actions = binding[gesture.field]
            local function select()
                UIManager:close(dialog)
                showActionPicker(page, gesture)
            end
            buttons[#buttons + 1] = {
                { text = gesture.label, callback = select },
                { text = Detector.hasActions(actions) and actionLabel({ actions = actions }, common_actions)
                    or "Nothing", callback = select },
            }
        end
        buttons[#buttons + 1] = back
    else
        buttons[#buttons + 1] = {
            {
                text = context_cfg.label .. " Bindings",
                callback = function() end,
            },
        }

        for i, binding in ipairs(bindings) do
            local idx = i
            buttons[#buttons + 1] = {
                {
                    text = bindingLabel(binding),
                    width = col_key,
                    callback = function()
                        UIManager:close(dialog)
                        startCapture(idx)
                    end,
                },
                {
                    text = bindingSummary(binding, common_actions),
                    width = col_act,
                    callback = function()
                        refresh(idx)
                    end,
                },
                {
                    text = "\xEF\x87\xB8",
                    width = col_del,
                    callback = function()
                        table.remove(bindings, idx)
                        saveCurrentBindings()
                        applyBindings(self)
                        refresh()
                    end,
                },
            }
        end

        buttons[#buttons + 1] = {{
            text = "Gesture Timing",
            callback = function() refresh("timing") end,
        }}
        buttons[#buttons + 1] = {
            {
                text = "+ Add Binding",
                callback = function()
                    bindings[#bindings + 1] = { keycode = nil, actions = {} }
                    saveCurrentBindings()
                    refresh()
                end,
            },
            {
                text = "Close",
                callback = function() UIManager:close(dialog) end,
            },
        }
    end

    local title_bar = TitleBar:new{
        width = sw - 2 * Size.padding.button,
        align = "center",
        with_bottom_line = true,
        title = title,
        right_icon = not page and "appbar.settings" or nil,
        right_icon_tap_callback = not page and function()
            UIManager:close(dialog)
            self:showInfoPanel()
        end,
    }

    local button_table = ButtonTable:new{
        width = sw - 2 * Size.padding.button,
        buttons = buttons,
        zero_sep = false,
    }

    local title_h = title_bar:getSize().h
    local btn_h = button_table:getSize().h
    local content
    if btn_h > sh - title_h then
        content = ScrollableContainer:new{
            dimen = Geom:new{ w = sw - 2 * Size.padding.button, h = sh - title_h },
            button_table,
        }
    else
        content = button_table
    end

    local frame = FrameContainer:new{
        radius = Size.radius.window,
        padding = 0,
        padding_top = 0,
        padding_bottom = 0,
        margin = 0,
        bordersize = Size.border.window,
        background = Blitbuffer.COLOR_WHITE,
        VerticalGroup:new{
            align = "left",
            title_bar,
            content,
        },
    }

    local movable = MovableContainer:new{ frame }

    dialog = InputContainer:new{
        ges_events = {
            TapClose = {
                GestureRange:new{
                    ges = "tap",
                    range = Geom:new{ x = 0, y = 0, w = screen_w, h = sh },
                }
            }
        },
        CenterContainer:new{
            dimen = Geom:new{ x = 0, y = 0, w = screen_w, h = sh },
            movable,
        }
    }

    function dialog:onTapClose(_, ges)
        if ges.pos:notIntersectWith(movable.dimen) then
            UIManager:close(self)
        end
        return true
    end

    UIManager:show(dialog)
end

return BluetoothTurner
