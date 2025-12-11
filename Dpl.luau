--[[
DPL Loader Module
-----------------
Author: dia3dze
License: MIT
Ownership: © dia3dze. This module is owned and maintained by dia3dze.
Distribution: Distributed via DPM (Dia3dze Package Manager).

Description:
A singleton loader that requires all ModuleScripts inside ReplicatedStorage.Packages
by default. Optionally, a custom folder can be provided. Loaded modules are accessible
via DPL[moduleName].

Usage:
local DPL = require(path_to_dpl)()
-- or
local DPL = require(path_to_dpl)(game.ReplicatedStorage.CustomFolder)

local Timer = DPL.Timer
local Repeater = DPL.Repeater
--]]

export type ModuleTable = { [string]: any }

local function DPL(folder: Instance?): ModuleTable
    local loaded: ModuleTable = {}

    folder = folder or game:GetService("ReplicatedStorage"):WaitForChild("Packages")

    for module in folder:GetChildren() do
        if module:IsA("ModuleScript") then
            local success, result = pcall(require, module)
            if success then
                loaded[module.Name] = result
            else
                warn("Failed to load module: " .. module.Name .. " - " .. tostring(result))
            end
        end
    end

    return loaded
end

return DPL
