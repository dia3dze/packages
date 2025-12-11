--[[
Repeater Module
---------------
Author: dia3dze
License: MIT
Ownership: © dia3dze. This module is owned and maintained by dia3dze.
Distribution: Distributed via DPM (Dia3dze Package Manager).

Description:
A singleton interval timer manager for Roblox that repeatedly calls a callback 
at specified intervals. Supports pause, resume, and querying time until next tick.
Also supports named references for convenient access.

Usage:
Repeater:Create("PrintRepeater", 5, function()
    print("Repeating every 5 seconds")
end)

local r = Repeater:GetReference("PrintRepeater")
r:Pause()
r:Resume()
--]]

export type RepeaterData = {
    name: string,
    interval: number,
    callback: () -> (),
    startTime: number,
    active: boolean,
    remaining: number?,
    Pause: (self: any) -> (),
    Resume: (self: any) -> (),
    TimeUntilNext: (self: any) -> number?
}

local Repeater: {
    repeaters: {[string]: RepeaterData},
    Create: (self: any, name: string, interval: number, callback: () -> ()) -> RepeaterData,
    GetReference: (self: any, name: string) -> RepeaterData,
    Pause: (self: any, name: string) -> (),
    Resume: (self: any, name: string) -> (),
    TimeUntilNext: (self: any, name: string) -> number?,
    ActiveRepeaters: (self: any) -> {string},
    [string]: any
} = {
    repeaters = {}
}

local function newRepeater(name: string, interval: number, callback: () -> ()): RepeaterData
    local self: RepeaterData
    self = {
        name = name,
        interval = interval,
        callback = callback,
        startTime = os.clock(),
        active = true
    }

    function self:Pause()
        if self.active then
            self.active = false
            self.remaining = self.interval - (os.clock() - self.startTime)
        end
    end

    function self:Resume()
        if not self.active then
            self.active = true
            local remaining = self.remaining or self.interval
            self.startTime = os.clock()

            task.spawn(function()
                while self.active do
                    local elapsed = os.clock() - self.startTime
                    if elapsed >= remaining then
                        self.callback()
                        self.startTime = os.clock()
                    end
                    task.wait()
                end
            end)
        end
    end

    function self:TimeUntilNext(): number?
        if self.active then
            local elapsed = os.clock() - self.startTime
            return math.max(0, self.interval - elapsed)
        end
        return nil
    end

    task.spawn(function()
        while self.active do
            local elapsed = os.clock() - self.startTime
            if elapsed >= interval then
                self.callback()
                self.startTime = os.clock()
            end
            task.wait()
        end
    end)

    return self
end

function Repeater:Create(name: string, interval: number, callback: () -> ()): RepeaterData
    if self.repeaters[name] then
        self.repeaters[name]:Pause()
    end
    local r = newRepeater(name, interval, callback)
    self.repeaters[name] = r
    return r
end

function Repeater:GetReference(name: string): RepeaterData
    local r = self.repeaters[name]
    if not r then
        error("Repeater '" .. name .. "' does not exist")
    end
    return r
end

function Repeater:Pause(name: string)
    self:GetReference(name):Pause()
end

function Repeater:Resume(name: string)
    self:GetReference(name):Resume()
end

function Repeater:TimeUntilNext(name: string): number?
    return self:GetReference(name):TimeUntilNext()
end

function Repeater:ActiveRepeaters(): {string}
    local active: {string} = {}
    for name, repeater in self.repeaters do
        if repeater.active then
            table.insert(active, name)
        end
    end
    return active
end

return Repeater
