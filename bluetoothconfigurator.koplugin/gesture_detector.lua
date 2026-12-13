-- All event times and deadlines use Android CLOCK_MONOTONIC milliseconds.
local Detector = {}
Detector.__index = Detector

function Detector.hasActions(actions)
    for key in pairs(actions or {}) do
        if key ~= "settings" then return true end
    end
    return false
end

function Detector.new(timing, scheduler, now, dispatch)
    return setmetatable({
        timing = timing, scheduler = scheduler, now = now, dispatch = dispatch,
        states = {},
    }, Detector)
end

function Detector:cancelTimer(state)
    if state.timer then
        self.scheduler:unschedule(state.timer)
        state.timer = nil
    end
end

function Detector:reset()
    for _, state in pairs(self.states) do self:cancelTimer(state) end
    self.states = {}
end

function Detector:at(state, deadline, callback)
    local function fire()
        if state.timer ~= fire then return end
        state.timer = nil
        callback()
    end
    state.timer = fire
    self.scheduler:scheduleIn(math.max(0, deadline - self.now()) / 1000, fire)
end

function Detector:emit(actions)
    if self.hasActions(actions) then self.dispatch(actions) end
end

-- Only called for bindings with at least one timed gesture.
function Detector:event(id, binding, down, time, canceled)
    local state = self.states[id]
    if down then
        if state and state.down then return end
        local second = false
        if state then
            self:cancelTimer(state)
            -- At the deadline the single click is due, even in a batched poll.
            second = time < state.deadline
            if not second then self:emit(binding.actions) end
        end
        state = { down = time, second = second }
        self.states[id] = state
        if self.hasActions(binding.long_press_actions) then
            state.hold = function()
                state.held = true
                if second then self:emit(binding.actions) end
                self:emit(binding.long_press_actions)
            end
            self:at(state, time + self.timing.long_press_ms, state.hold)
        end
        return
    end

    if not state or not state.down then return end
    self:cancelTimer(state)
    self.states[id] = nil
    if state.held then return end
    if canceled then
        -- Only the first click of a canceled pair was completed.
        if state.second then self:emit(binding.actions) end
        return
    end
    -- A whole down/up pair can arrive in one poll before timers get to run.
    if state.hold and time - state.down >= self.timing.long_press_ms then
        state.hold()
    elseif state.second then
        self:emit(binding.double_click_actions)
    elseif self.hasActions(binding.double_click_actions) then
        local pending = { deadline = time + self.timing.double_click_ms }
        self.states[id] = pending
        self:at(pending, pending.deadline, function()
            self.states[id] = nil
            self:emit(binding.actions)
        end)
    else
        self:emit(binding.actions)
    end
end

return Detector
