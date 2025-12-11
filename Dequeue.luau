--[[
Deque Module
------------
Author: dia3dze
License: MIT
Ownership: © dia3dze. This module is owned and maintained by dia3dze.
Distribution: Distributed via DPM (Dia3dze Package Manager).

Description:
A singleton double-ended queue (Deque) manager for Roblox. Supports
enqueueing and dequeueing from both front and back, peeking, checking
size, and clearing the deque. Named deques are stored globally in the
singleton, but references can also be retrieved for convenient use.

Usage:
Deque:Create("mydq")
Deque:PushBack("mydq", "task1")
Deque:PushFront("mydq", "task0")

local dq = Deque:GetReference("mydq")
dq:PopFront() --> "task0"
--]]

export type DequeInstance<T> = {
    items: { [number]: T },
    PushFront: (self: any, value: T) -> (),
    PushBack: (self: any, value: T) -> (),
    PopFront: (self: any) -> T?,
    PopBack: (self: any) -> T?,
    PeekFront: (self: any) -> T?,
    PeekBack: (self: any) -> T?,
    Size: (self: any) -> number,
    Clear: (self: any) -> (),
}

local Deque: {
    deques: {[string]: DequeInstance<any>},
    Create: (self: any, name: string) -> DequeInstance<any>,
    GetReference: (self: any, name: string) -> DequeInstance<any>,
    PushFront: (self: any, name: string, value: any) -> (),
    PushBack: (self: any, name: string, value: any) -> (),
    PopFront: (self: any, name: string) -> any?,
    PopBack: (self: any, name: string) -> any?,
    PeekFront: (self: any, name: string) -> any?,
    PeekBack: (self: any, name: string) -> any?,
    Size: (self: any, name: string) -> number,
    Clear: (self: any, name: string) -> (),
    [string]: any
} = {
    deques = {}
}

local function newDeque<T>(): DequeInstance<T>
    local self: DequeInstance<T>
    self = {
        items = {},
        PushFront = function(self, value: T)
            table.insert(self.items, 1, value)
        end,
        PushBack = function(self, value: T)
            self.items[#self.items + 1] = value
        end,
        PopFront = function(self): T?
            if #self.items == 0 then return nil end
            return table.remove(self.items, 1)
        end,
        PopBack = function(self): T?
            if #self.items == 0 then return nil end
            return table.remove(self.items)
        end,
        PeekFront = function(self): T?
            return self.items[1]
        end,
        PeekBack = function(self): T?
            return self.items[#self.items]
        end,
        Size = function(self): number
            return #self.items
        end,
        Clear = function(self)
            self.items = {}
        end,
    }
    return self
end

function Deque:Create(name: string): DequeInstance<any>
    if not self.deques[name] then
        self.deques[name] = newDeque()
    end
    return self.deques[name]
end

function Deque:GetReference(name: string): DequeInstance<any>
    return self:Create(name)
end

function Deque:PushFront(name: string, value: any)
    self:Create(name):PushFront(value)
end

function Deque:PushBack(name: string, value: any)
    self:Create(name):PushBack(value)
end

function Deque:PopFront(name: string)
    return self:Create(name):PopFront()
end

function Deque:PopBack(name: string)
    return self:Create(name):PopBack()
end

function Deque:PeekFront(name: string)
    return self:Create(name):PeekFront()
end

function Deque:PeekBack(name: string)
    return self:Create(name):PeekBack()
end

function Deque:Size(name: string)
    return self:Create(name):Size()
end

function Deque:Clear(name: string)
    self:Create(name):Clear()
end

return Deque
