--[[
Enum Module
-----------
Author: dia3dze
License: MIT
Ownership: © dia3dze. This module is owned and maintained by dia3dze.
Distribution: Distributed via DPM (Dia3dze Package Manager).

Description:
A singleton Enum manager for Roblox. Supports globally tracked named enums.
Enums can be accessed via singleton methods or retrieved as references.

Usage:
Enum:Create("Colors", {Red = 1, Green = 2, Blue = 3})
local colors = Enum:GetReference("Colors")
print(colors.Red) --> 1
--]]

export type EnumTable = { [string]: any }

local Enum: {
    enums: { [string]: EnumTable },
    Create: (self: any, name: string, values: EnumTable) -> EnumTable,
    GetReference: (self: any, name: string) -> EnumTable,
    [string]: any
} = {
    enums = {}
}

function Enum:Create(name: string, values: EnumTable): EnumTable
    if not self.enums[name] then
        local newEnum: EnumTable = {}
        for key, value in values do
            newEnum[key] = value
        end
        self.enums[name] = newEnum
    end
    return self.enums[name]
end

function Enum:GetReference(name: string): EnumTable
    return self.enums[name] or error("Enum '" .. name .. "' does not exist")
end

return Enum
