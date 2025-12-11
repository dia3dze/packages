--[[
FZF Module (Workspace Search)
-----------------------------
Author: dia3dze
License: MIT
Ownership: © dia3dze. This module is owned and maintained by dia3dze.
Distribution: Distributed via DPM (Dia3dze Package Manager).

Description:
A singleton fuzzy finder that searches Roblox Instances in the Workspace.
Supports optional scoping to a specific folder and fuzzy matching on Instance names.

Usage:
local FZF = require(path_to_module)

FZF:Create("WorkspaceFinder")

local results = FZF:GetReference("WorkspaceFinder"):Search("part") -- searches all Workspace
local folder = game.Workspace:WaitForChild("Enemies")
local results2 = FZF:GetReference("WorkspaceFinder"):Search("orc", folder) -- searches only Enemies folder
--]]

export type FZFData = {
    name: string,
    Search: (self: any, query: string, root: Instance?) -> {Instance}
}

local FZF: {
    finders: {[string]: FZFData},
    Create: (self: any, name: string) -> FZFData,
    GetReference: (self: any, name: string) -> FZFData,
    [string]: any
} = {
    finders = {}
}

local function fuzzyMatch(str: string, query: string): boolean
    str = str:lower()
    query = query:lower()
    local index = 1
    for i = 1, #str do
        if str:sub(i,i) == query:sub(index,index) then
            index += 1
            if index > #query then
                return true
            end
        end
    end
    return false
end

local function newFinder(name: string): FZFData
    local self: FZFData
    self = {
        name = name
    }

    function self:Search(query: string, root: Instance?): {Instance}
        local results: {Instance} = {}
        root = root or game.Workspace
        local function recurse(parent: Instance)
            for _, child in parent:GetChildren() do
                if fuzzyMatch(child.Name, query) then
                    table.insert(results, child)
                end
                recurse(child)
            end
        end
        recurse(root)
        return results
    end

    return self
end

function FZF:Create(name: string): FZFData
    if not self.finders[name] then
        self.finders[name] = newFinder(name)
    end
    return self.finders[name]
end

function FZF:GetReference(name: string): FZFData
    local f = self.finders[name]
    if not f then
        error("FZF finder '" .. name .. "' does not exist")
    end
    return f
end

return FZF
