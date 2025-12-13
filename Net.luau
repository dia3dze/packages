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
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}
local Handlers = {}

local RemoteFolder = ReplicatedStorage:FindFirstChild("NetRemotes")
if not RemoteFolder then
    RemoteFolder = Instance.new("Folder")
    RemoteFolder.Name = "NetRemotes"
    RemoteFolder.Parent = ReplicatedStorage
    
    if RunService:IsServer() then
        Instance.new("RemoteEvent", RemoteFolder).Name = "Event"
        Instance.new("RemoteFunction", RemoteFolder).Name = "Function"
    end
end

local Event = RemoteFolder:WaitForChild("Event")
local Func = RemoteFolder:WaitForChild("Function")

if RunService:IsServer() then
    
    Event.OnServerEvent:Connect(function(player, id, ...)
        if Handlers[id] then
            Handlers[id](player, ...)
        end
    end)

    Func.OnServerInvoke = function(player, id, ...)
        if Handlers[id] then
            return Handlers[id](player, ...)
        end
        return nil
    end

    function Net:Listen(id, callback)
        Handlers[id] = callback
    end

    function Net:FireClient(player, id, ...)
        Event:FireClient(player, id, ...)
    end

    function Net:FireAll(id, ...)
        Event:FireAllClients(id, ...)
    end

else
    
    Event.OnClientEvent:Connect(function(id, ...)
        if Handlers[id] then
            Handlers[id](...)
        end
    end)

    function Net:Listen(id, callback)
        Handlers[id] = callback
    end

    function Net:Fire(id, ...)
        Event:FireServer(id, ...)
    end

    function Net:Invoke(id, ...)
        return Func:InvokeServer(id, ...)
    end
end

return Net