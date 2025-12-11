--[[
Net Module
----------
Author: dia3dze
License: MIT
Ownership: © dia3dze. This module is owned and maintained by dia3dze.
Distribution: Distributed via DPM (Dia3dze Package Manager).

Description:
A singleton network manager for Roblox that automatically creates and caches 
RemoteEvents and RemoteFunctions in ReplicatedStorage. Provides a simple API 
to connect events, handle functions, and invoke client functions.

Usage:
local Net = require(path_to_module)

Net:Connect("PlayerJoined", function(player)
    print(player.Name .. " joined!")
end)

Net:Handle("GetData", function(player)
    return {score = 100}
end)

local result = Net:Invoke("GetData")
--]]

export type RemoteEventTable = { [string]: RemoteEvent }
export type RemoteFunctionTable = { [string]: RemoteFunction }

local Net: {
    RemoteEvents: RemoteEventTable,
    RemoteFunctions: RemoteFunctionTable,
    RemoteEvent: (self: any, name: string) -> RemoteEvent,
    RemoteFunction: (self: any, name: string) -> RemoteFunction,
    Connect: (self: any, name: string, fn: (...any) -> ()) -> RBXScriptConnection,
    Invoke: (self: any, name: string, ...any) -> any,
    Handle: (self: any, name: string, fn: (...any) -> any) -> (),
    [string]: any
} = {
    RemoteEvents = {},
    RemoteFunctions = {}
}

local function checkPath(folderName: string): Folder
    local folder = game:GetService("ReplicatedStorage"):FindFirstChild(folderName)
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = folderName
        folder.Parent = game:GetService("ReplicatedStorage")
    end
    return folder :: Folder
end

function Net:RemoteEvent(name: string): RemoteEvent
    if self.RemoteEvents[name] then
        return self.RemoteEvents[name]
    end
    local folder = checkPath("Events")
    local RemoteEvent = Instance.new("RemoteEvent")
    RemoteEvent.Name = name
    RemoteEvent.Parent = folder
    self.RemoteEvents[name] = RemoteEvent
    return RemoteEvent
end

function Net:RemoteFunction(name: string): RemoteFunction
    if self.RemoteFunctions[name] then
        return self.RemoteFunctions[name]
    end
    local folder = checkPath("Functions")
    local RemoteFunction = Instance.new("RemoteFunction")
    RemoteFunction.Name = name
    RemoteFunction.Parent = folder
    self.RemoteFunctions[name] = RemoteFunction
    return RemoteFunction
end

function Net:Connect(name: string, fn: (...any) -> ()): RBXScriptConnection
    local RemoteEvent = self:RemoteEvent(name)
    return RemoteEvent.OnServerEvent:Connect(fn)
end

function Net:Invoke(name: string, ...: any): any
    local RemoteFunction = self:RemoteFunction(name)
    return RemoteFunction:InvokeClient(...)
end

function Net:Handle(name: string, fn: (...any) -> any)
    local RemoteFunction = self:RemoteFunction(name)
    RemoteFunction.OnServerInvoke = fn
end

return Net
