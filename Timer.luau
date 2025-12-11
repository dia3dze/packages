--[[
Timer Module
------------
Author: dia3dze
License: MIT
Ownership: © dia3dze. This module is owned and maintained by dia3dze.
Distribution: Distributed via DPM (Dia3dze Package Manager).

Description:
A singleton timer manager for Roblox that allows creation of autonomous timers.
Timers automatically run and call their callbacks when finished. Supports
pausing, resuming, querying time left, and listing active timers.
Also supports named timer references for convenient usage.

Usage:
Timer:Create("TestTimer", 5, function()
    print("Timer finished!")
end)

local t = Timer:GetReference("TestTimer")
t:Pause()
t:Resume()
--]]

export type TimerData = {
    name: string,
    duration: number,
    callback: () -> (),
    startTime: number,
    active: boolean,
    remaining: number?,
    Pause: (self: any) -> (),
    Resume: (self: any) -> (),
    TimeLeft: (self: any) -> number?
}

local Timer: {
    timers: {[string]: TimerData},
    Create: (self: any, name: string, duration: number, callback: () -> ()) -> TimerData,
    GetReference: (self: any, name: string) -> TimerData,
    Pause: (self: any, name: string) -> (),
    Resume: (self: any, name: string) -> (),
    TimeLeft: (self: any, name: string) -> number?,
    ActiveTimers: (self: any) -> {string},
    [string]: any
} = {
    timers = {}
}

local function newTimer(name: string, duration: number, callback: () -> ()): TimerData
    local self: TimerData
    self = {
        name = name,
        duration = duration,
        callback = callback,
        startTime = os.clock(),
        active = true
    }

    function self:Pause()
        if self.active then
            self.active = false
            self.remaining = self.duration - (os.clock() - self.startTime)
        end
    end

    function self:Resume()
        if not self.active then
            self.active = true
            local remaining = self.remaining or self.duration
            self.duration = remaining
            self.startTime = os.clock()

            task.spawn(function()
                while self.active do
                    local elapsed = os.clock() - self.startTime
                    if elapsed >= remaining then
                        self.callback()
                        Timer.timers[name] = nil
                        break
                    end
                    task.wait()
                end
            end)
        end
    end

    function self:TimeLeft(): number?
        if self.active then
            local elapsed = os.clock() - self.startTime
            return math.max(0, self.duration - elapsed)
        end
        return nil
    end

    task.spawn(function()
        while self.active do
            local elapsed = os.clock() - self.startTime
            if elapsed >= self.duration then
                self.callback()
                Timer.timers[name] = nil
                break
            end
            task.wait()
        end
    end)

    return self
end

function Timer:Create(name: string, duration: number, callback: () -> ()): TimerData
    if self.timers[name] then
        self.timers[name]:Pause()
    end
    local t = newTimer(name, duration, callback)
    self.timers[name] = t
    return t
end

function Timer:GetReference(name: string): TimerData
    local t = self.timers[name]
    if not t then
        error("Timer '" .. name .. "' does not exist")
    end
    return t
end

function Timer:Pause(name: string)
    local t = self:GetReference(name)
    t:Pause()
end

function Timer:Resume(name: string)
    local t = self:GetReference(name)
    t:Resume()
end

function Timer:TimeLeft(name: string): number?
    local t = self:GetReference(name)
    return t:TimeLeft()
end

function Timer:ActiveTimers(): {string}
    local active: {string} = {}
    for name, timer in self.timers do
        if timer.active then
            table.insert(active, name)
        end
    end
    return active
end

return Timer
