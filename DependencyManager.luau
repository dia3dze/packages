--[[
DependencyManager Module
------------------------
Author: dia3dze
License: MIT
Ownership: © dia3dze. This module is owned and maintained by dia3dze.
Distribution: Distributed via DPM (Dia3dze Package Manager).

Description:
A singleton manager for services with dependencies. Allows registration of
services and ensures Init functions are called in dependency order.

Usage:
local DependencyManager = require(path_to_module)

DependencyManager:Register(ServiceA)
DependencyManager:Register(ServiceB)
DependencyManager:InitAll()
--]]

export type Service = {
    Name: string,
    Dependencies: {string}?,
    Init: (() -> ())?,
    [string]: any
}

local DependencyManager: {
    Services: {[string]: Service},
    Register: (self: any, service: Service) -> (),
    Get: (self: any, name: string) -> Service?,
    InitAll: (self: any) -> (),
    [string]: any
} = {
    Services = {}
}

local function topologicalSort(services: {[string]: Service}): {Service}
    local sorted = {}
    local visited = {}
    local temp = {}

    local function visit(svc)
        if temp[svc.Name] then
            error("Circular dependency detected in service: " .. svc.Name)
        end
        if not visited[svc.Name] then
            temp[svc.Name] = true
            if svc.Dependencies then
                for _, depName in svc.Dependencies do
                    local dep = services[depName]
                    if dep then
                        visit(dep)
                    else
                        error("Dependency not found: " .. depName .. " for service: " .. svc.Name)
                    end
                end
            end
            temp[svc.Name] = nil
            visited[svc.Name] = true
            table.insert(sorted, svc)
        end
    end

    for _, svc in services do
        visit(svc)
    end

    return sorted
end

function DependencyManager:Register(service: Service)
    self.Services[service.Name] = service
end

function DependencyManager:Get(name: string): Service?
    return self.Services[name]
end

function DependencyManager:InitAll()
    local sorted = topologicalSort(self.Services)
    for _, svc in sorted do
        if svc.Init then
            svc:Init()
        end
    end
end

return DependencyManager
