-- Run from the repository root with luajit tests/gestures.lua.
local Detector = dofile("bluetoothconfigurator.koplugin/gesture_detector.lua")
local now, tasks, log = 0, {}, {}
local scheduler = {}
function scheduler:scheduleIn(seconds, fn)
    tasks[fn] = now + seconds * 1000
end
function scheduler:unschedule(fn)
    tasks[fn] = nil
end
local function advance(t)
    while true do
        local first, at
        for fn, deadline in pairs(tasks) do
            if deadline <= t and (not at or deadline < at) then
                first, at = fn, deadline
            end
        end
        if not first then break end
        now, tasks[first] = at, nil
        first()
    end
    now = t
end
local function clock() return now end
local function emit(actions)
    log[#log + 1] = actions.name or assert(next(actions), "unexpected empty dispatch")
end
local function check(expected)
    local actual = table.concat(log, ",")
    assert(actual == expected, "expected [" .. expected .. "], got [" .. actual .. "]")
    log = {}
end
local binding = {
    actions = {name="single"}, long_press_actions = {name="long"}, double_click_actions = {name="double"},
}
local detector = Detector.new({long_press_ms=500, double_click_ms=300}, scheduler, clock, emit)
local function event(t, down, id)
    advance(t)
    detector:event(id or "1:96", binding, down, t)
end
event(0,true)
event(50,false)
advance(349)
check("")
advance(350)
check("single")
event(400,true)
event(450,false)
event(749,true)
event(800,false)
check("double")
event(900,true)
event(950,true)
advance(1399)
check("")
advance(1400)
check("long")
event(3900,false)
check("")
event(4000,true)
event(4100,false)
event(4200,true)
advance(4700)
check("single,long")
event(4800,false)
event(4900,true)
event(4950,false)
event(5000,true,"2:96")
event(5050,false,"2:96")
event(5060,true,"1:97")
event(5070,false,"1:97")
advance(5400)
check("single,single,single")
event(5500,true)
event(5550,false)
event(5600,true,"2:96")
detector:reset()
advance(6200)
check("")
-- Poll batch received after the native event timestamps.
detector:event("a", binding, true, 5500)
detector:event("a", binding, false, 6000)
check("long")
-- A second press exactly at expiry is a new click, even if timers haven't run.
detector:event("a", binding, true, 5500)
detector:event("a", binding, false, 5550)
detector:event("a", binding, true, 5850)
detector:event("a", binding, false, 5900)
advance(6200)
check("single,single")
-- Canceling a press must not turn it into a click or a late hold.
detector:event("a", binding, true, 5500)
detector:event("a", binding, false, 6100, true)
check("")
detector:event("a", binding, true, 5900)
detector:event("a", binding, false, 5950)
detector:event("a", binding, true, 6000)
detector:event("a", binding, false, 6100, true)
check("single")
assert(not next(tasks))
binding.double_click_actions = {settings={}}
event(6300,true)
event(6799,false)
check("single")
assert(not next(tasks))
binding.actions = {}
event(6800,true)
event(6810,false)
check("")
binding.long_press_actions = nil
binding.double_click_actions = {name="double"}
event(6900,true)
event(6910,false)
event(6920,true)
event(6930,false)
check("double")
assert(not next(tasks))
print("Gesture timing passed")

-- Exercise the real plugin routing and picker with a minimal KOReader host.
local input = { supports_routing=true, nowMs=clock }
local device = { input={input=input,event_map={}}, isAndroid=function() return false end,
    screen={getWidth=function() return 600 end,getHeight=function() return 800 end} }
local settings = {bindings_reader={{keycode=96, action="next_page", scope="controllers"}}}
function settings:readSetting(key) return self[key] end
function settings:saveSetting(key,value) self[key]=value end
function settings:flush() end
G_reader_settings = settings
local widget = {}
function widget:new(obj) return setmetatable(obj,{__index=self}) end
widget.extend = widget.new
function widget:getSize() return {h=100} end
function widget:updateItems() end
local shown, buttons
function scheduler:show(obj) shown=obj end
function scheduler:close() end
scheduler._window_stack = {}
local activity = 0
scheduler.event_hook = {execute=function(_, event)
    assert(event == "InputEvent")
    activity = activity + 1
end}
package.loaded["ui/uimanager"] = scheduler
package.loaded.device = device
package.loaded.datastorage = {getSettingsDir=function() return "." end}
package.loaded.luasettings = {open=function() return settings end}
package.loaded.logger = {}
package.loaded.dispatcher = {
    init=function() end, registerAction=function() end,
    execute=function(_,actions) emit(actions) end,
    addSubMenu=function(_,_,items) items[1]={text="Nothing"} end,
    menuTextFunc=function() return "custom" end,
}
for _,name in ipairs({"container/inputcontainer","container/centercontainer","container/framecontainer",
    "container/movablecontainer","container/scrollablecontainer","verticalgroup","titlebar","infomessage",
    "menu","spinwidget"}) do package.loaded["ui/widget/"..name]=widget end
package.loaded["ui/widget/buttontable"] = {new=function(_,obj) buttons=obj.buttons return widget:new(obj) end}
package.loaded["ui/size"] = {border={window=1},padding={button=1},line={medium=1},radius={window=1}}
package.loaded["ui/geometry"] = widget
package.loaded["ui/gesturerange"] = widget
package.loaded["ffi/blitbuffer"] = {}
local plugin = dofile("bluetoothconfigurator.koplugin/main.lua")
plugin.path = "bluetoothconfigurator.koplugin"
plugin.ui = {document=true,menu={registerToMainMenu=function() end}}
plugin:init()
advance(7100)
local row = settings.bindings_reader[1]
assert(row.actions.page_jmp == 1)
local function route(down,repeat_count)
    return input.route_key(96,{}, "1:96",down,now,repeat_count or 0)
end
assert(route(true)==10001 and route(false)==10001 and not next(tasks))
plugin:showSettings()
buttons[2][2].callback()
assert(buttons[3][1].text=="Double Click")
buttons[3][2].callback()
local picker=shown
picker:onMenuSelect(picker.item_table[3].sub_item_table[3])
advance(now)
assert(row.double_click_actions.next_chapter and row.actions.page_jmp==1)
assert(input.route_key(96,{keyboard_type=2},"2:96",true,now,0)==96)
route(true)
route(false)
route(true)
route(false)
check("") -- Dispatcher runs on the next UI tick.
advance(now)
check("next_chapter")
assert(activity == 1)
route(true)
route(false)
route(true)
route(false)
input.cancel_gestures()
advance(now)
check("")
assert(route(true)==false and route(true,1)==false and route(false)==false)
plugin:onSuspend()
advance(7500)
check("")
buttons[3][1].callback()
picker=shown
local bookmark = picker.item_table[3].sub_item_table[5]
picker:onMenuHold(bookmark)
assert(row.double_click_actions.next_chapter and row.double_click_actions.toggle_bookmark)
picker:onMenuHold(bookmark)
assert(row.double_click_actions.next_chapter and not row.double_click_actions.toggle_bookmark)
assert(row.actions.page_jmp == 1)
picker:onMenuSelect(picker.item_table[1])
picker:onClose()
advance(now)
assert(route(true)==10001 and route(false)==10001 and not next(tasks))
buttons[4][1].callback()
buttons[#buttons-1][1].callback()
buttons[1][1].callback()
assert(shown.value_step == 50 and shown.value_hold_step == 200)
shown.value=711
shown.callback(shown)
assert(settings.long_press_ms==700)
buttons[2][1].callback()
assert(shown.value_step == 25 and shown.value_hold_step == 100)
shown.value=425
shown.callback(shown)
assert(settings.double_click_ms==425)
row.long_press_actions={name="long"}
plugin:showSettings()
device.input._key_ev_handler = function() end
route(true)
route(false)
device.input._key_ev_handler = nil
advance(now)
check("")
assert(activity == 1)
route(true)
input.route_key(96, {}, "1:96", false, now, 0, true)
advance(now)
check("")
route(true)
advance(8100)
check("")
advance(8200)
check("long")
route(false)
buttons[#buttons-1][1].callback()
buttons[3][1].callback()
assert(settings.double_click_ms==300 and settings.long_press_ms==500)
assert(row.actions.page_jmp==1 and row.long_press_actions.name=="long")
route(true)
route(false)
advance(now)
check("page_jmp")
route(true)
plugin:onCloseDocument()
advance(9000)
check("")
assert(route(true)==96)

-- Capture the same key for one keyboard in File Manager. Other keyboards
-- still type normally, and the Reader binding survives a context change.
plugin.ui.document = nil
plugin:showSettings()
buttons[#buttons][1].callback()
buttons[2][1].callback()
local keyboard = {keyboard_type=2, name="Remote", vendor_id=1, product_id=2}
input.capture_callback(96, keyboard)
buttons[2][1].callback()
picker = shown
picker:onMenuSelect(picker.item_table[3].sub_item_table[4])
advance(now)
assert(settings.bindings_filemanager[1].long_press_actions.history)
assert(input.route_key(96, {keyboard_type=2, name="Other"}, "2:96", true, now, 0) == 96)
assert(input.route_key(96, keyboard, "3:96", true, now, 0) == false)
advance(now + 500)
check("history")
input.route_key(96, keyboard, "3:96", false, now, 0)
plugin.ui.document = true
plugin:showSettings()
assert(buttons[2][2].text == "Next Page +1")
assert(input.route_key(96, keyboard, "3:96", true, now, 0) == 96)
assert(not next(tasks))
print("Routing, settings and picker passed")
