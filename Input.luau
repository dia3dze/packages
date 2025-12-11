--[[
Input Module
------------
Author: dia3dze
License: MIT
Ownership: © dia3dze. This module is owned and maintained by dia3dze.
Distribution: Distributed via DPM (Dia3dze Package Manager).

Description:
A singleton input manager for Roblox that unifies keyboard, mouse, touch, and 
gamepad input under Actions. Supports action states, events, and observing 
preferred input type.
--]]

local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

export type ActionData = {
    name: string,
    inputs: {Enum.UserInputType | Enum.KeyCode},
    active: boolean,
    OnActionDown: BindableEvent,
    OnActionUp: BindableEvent
}

local Input = {}
Input._actions = {}
Input._preferredInputObservers = {}

local function newAction(name: string, inputs: {Enum.UserInputType | Enum.KeyCode}): ActionData
    return {
        name = name,
        inputs = inputs,
        active = false,
        OnActionDown = Instance.new("BindableEvent"),
        OnActionUp = Instance.new("BindableEvent")
    }
end

function Input:CreateAction(name: string, inputs: {Enum.UserInputType | Enum.KeyCode}): ActionData
    if self._actions[name] then
        error("Action '" .. name .. "' already exists")
    end
    local action = newAction(name, inputs)
    self._actions[name] = action
    for _, input in inputs do
        if typeof(input) == "EnumItem" and input.EnumType == Enum.KeyCode then
            ContextActionService:BindAction(name, function(_, state, inputObject)
                if state == Enum.UserInputState.Begin then
                    if not action.active then
                        action.active = true
                        action.OnActionDown:Fire()
                    end
                elseif state == Enum.UserInputState.End then
                    if action.active then
                        action.active = false
                        action.OnActionUp:Fire()
                    end
                end
            end, false, input)
        end
    end
    return action
end

function Input:GetAction(name: string): ActionData
    local action = self._actions[name]
    if not action then
        error("Action '" .. name .. "' does not exist")
    end
    return action
end

function Input:IsActionDown(name: string): boolean
    local action = self:GetAction(name)
    return action.active
end

function Input:AllActionsDown(names: {string}): boolean
    for _, name in names do
        if not self:IsActionDown(name) then
            return false
        end
    end
    return true
end

function Input:AnyActionsDown(names: {string}): boolean
    for _, name in names do
        if self:IsActionDown(name) then
            return true
        end
    end
    return false
end

local function updateActionsForInput(input: Enum.UserInputType | Enum.KeyCode, pressed: boolean)
    for _, action in Input._actions do
        if table.find(action.inputs, input) then
            if pressed and not action.active then
                action.active = true
                action.OnActionDown:Fire()
            elseif not pressed and action.active then
                action.active = false
                action.OnActionUp:Fire()
            end
        end
    end
end

UserInputService.InputBegan:Connect(function(input)
    updateActionsForInput(input.UserInputType, true)
    if input.UserInputType == Enum.UserInputType.Keyboard then
        updateActionsForInput(input.KeyCode, true)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    updateActionsForInput(input.UserInputType, false)
    if input.UserInputType == Enum.UserInputType.Keyboard then
        updateActionsForInput(input.KeyCode, false)
    end
end)

function Input:observePreferredInput(handler: (preferred: Enum.PreferredInput) -> (() -> ())?): () -> ()
    local disconnects = {}
    local function fire(preferred)
        local disconnect = handler(preferred)
        if disconnect then
            table.insert(disconnects, disconnect)
        end
    end
    local conn = UserInputService.LastInputTypeChanged:Connect(function()
        fire(UserInputService:GetLastInputType())
    end)
    fire(UserInputService:GetLastInputType())
    return function()
        conn:Disconnect()
        for _, d in disconnects do
            if d then d() end
        end
    end
end

return Input
