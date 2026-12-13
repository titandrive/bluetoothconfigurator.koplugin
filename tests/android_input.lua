-- Exercise the Android backend through its public poll loop without a device.
local C = { LOOPER_ID_MAIN=1, LOOPER_ID_INPUT=2, AINPUT_EVENT_TYPE_KEY=1, AINPUT_EVENT_TYPE_MOTION=2,
    APP_CMD_LOST_FOCUS=7, EV_MSC=4, AMOTION_EVENT_ACTION_MASK=255, AMOTION_EVENT_ACTION_CANCEL=3,
    AKEY_EVENT_ACTION_DOWN=0, AKEY_EVENT_ACTION_UP=1, EV_SYN=0, SYN_REPORT=0, EV_KEY=1 }
local queue = {}
local commands = {}
local function noop() end
local function timestamp(e) return e.ms * 1000000 end
function C.clock_gettime(_, ts) ts.tv_sec, ts.tv_nsec = 1, 234000000 end
package.loaded.ffi = {C=C, cdef=noop, cast=noop, new=function() return {} end}
package.loaded["ffi/posix_h"] = {}
package.loaded["ffi/linux_input_h"] = {}
package.loaded.android = {
    app={destroyRequested=0}, isTouchscreenIgnored=function() return true end,
    glue={
        android_app_read_cmd=function() return table.remove(commands, 1) or -1 end,
        android_app_pre_exec_cmd=noop, android_app_post_exec_cmd=noop,
    },
    lib={
        ALooper_pollOnce=function() return commands[1] and C.LOOPER_ID_MAIN or C.LOOPER_ID_INPUT end,
        AInputQueue_getEvent=function(_,ptr)
            ptr[0]=table.remove(queue,1)
            return ptr[0] and 0 or -1
        end,
        AInputQueue_preDispatchEvent=function() return 0 end,
        AInputQueue_finishEvent=noop,
        AInputEvent_getType=function(e) return e.code and 1 or 2 end,
        AInputEvent_getSource=function() return 0x01000010 end,
        AInputEvent_getDeviceId=function(e) return e.id end,
        AKeyEvent_getKeyCode=function(e) return e.code end,
        AKeyEvent_getAction=function(e) return e.action end,
        AKeyEvent_getFlags=function(e) return e.flags or 0 end,
        AMotionEvent_getAction=function(e) return e.action or 2 end,
        AKeyEvent_getRepeatCount=function(e) return e.repeats or 0 end,
        AKeyEvent_getEventTime=timestamp, AMotionEvent_getEventTime=timestamp,
        AMotionEvent_getAxisValue=function(e,axis) return e[axis] or 0 end,
    },
}
local input = dofile("bluetoothconfigurator.koplugin/input_android_patched.lua")
assert(input.nowMs() == 1234)
local seen = {}
input.route_key=function(code,_,id,down,time,repeats,canceled)
    seen[#seen+1]=id .. (down and "+" or "-") .. time .. "/" .. repeats .. (canceled and "!" or "")
    if code==97 then return 10001 end
    return false
end
queue={
    {id=1,ms=10,code=96,action=0}, {id=1,ms=11,code=96,action=0,repeats=1},
    {id=1,ms=12,code=96,action=1}, {id=1,ms=13,[15]=1,[17]=1},
    {id=2,ms=14,[15]=1}, {id=1,ms=15}, {id=2,ms=16},
    {id=2,ms=17,code=97,action=0}, {id=2,ms=18,code=97,action=1},
}
local ok, events = input.waitForEvent()
assert(ok)
assert(table.concat(seen,",")=="1:96+10/0,1:96+11/1,1:96-12/0,1:22+13/0,1:104+13/0,"
    .."2:22+14/0,1:22-15/0,1:104-15/0,2:22-16/0,2:97+17/0,2:97-18/0",table.concat(seen,","))
for i=1,#events-2 do assert(events[i].type==C.EV_SYN) end
assert(events[#events-1].code==10001 and events[#events-1].value==1)
assert(events[#events].code==10001 and events[#events].value==0)
local captured
input.capture_callback=function(code) captured=code end
queue={{id=1,ms=19,[18]=1},{id=1,ms=20}}
input.waitForEvent()
assert(captured==105 and #seen==11)

-- The key down alone must wake the UI. Repeats and release stay out of routing.
input.capture_callback=function(code) captured=code end
queue={{id=1,ms=21,code=96,action=0}}
ok, events = input.waitForEvent()
assert(ok and #events == 1 and events[1].type == C.EV_SYN and captured == 96)
queue={{id=1,ms=22,code=96,action=0,repeats=1},{id=1,ms=23,code=96,action=1}}
assert(not input.waitForEvent() and #seen == 11)

seen = {}
queue={
    {id=1,ms=24,code=96,action=0}, {id=1,ms=25,code=96,action=1,flags=0x28},
    {id=1,ms=26,[17]=1}, {id=1,ms=27,[17]=1,action=C.AMOTION_EVENT_ACTION_CANCEL},
    {id=1,ms=28,[17]=1},
}
assert(input.waitForEvent())
assert(table.concat(seen,",") == "1:96+24/0,1:96-25/0!,1:104+26/0,1:104-27/0!,1:104+28/0")

local canceled = false
input.cancel_gestures = function() canceled = true end
commands = {C.APP_CMD_LOST_FOCUS}
ok, events = input.waitForEvent()
assert(ok and canceled and events[1].code == C.APP_CMD_LOST_FOCUS)
queue = {{id=1,ms=29,[17]=1}}
assert(input.waitForEvent() and seen[6] == "1:104+29/0")
print("Android input passed")
