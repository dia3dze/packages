--[[
Db Module
---------
Author: dia3dze
License: MIT
Ownership: © dia3dze. This module is owned and maintained by dia3dze.
Distribution: Distributed via DPM (Dia3dze Package Manager).

Description:
A singleton SQL-like in-memory database module for Roblox.
Supports Local (non-persistent) and Server (persistent via DataStores) tables.
SQL-style queries supported include SELECT, INSERT, UPDATE, DELETE, and WHERE clauses.
Multi-statement support via semicolon `;`. Stored procedures supported.

Usage:
local Db = require(path.to.Db):GetInstance()

Db:Query("INSERT INTO Local.Users (id, name) VALUES (1, 'Alice')")
local results = Db:Query("SELECT * FROM Local.Users WHERE id = 1")

Db:RegisterProcedure("AddUser", "INSERT INTO Local.Users (id, name) VALUES (2, 'Bob')")
Db:CallProcedure("AddUser")
--]]

local DataStoreService = game:GetService("DataStoreService")

export type Row = {[string]: any}
export type Db = {
    GetInstance: () -> Db,
    Query: (self: Db, query: string) -> ({Row}?),
    RegisterProcedure: (self: Db, name: string, sql: string) -> (),
    CallProcedure: (self: Db, name: string) -> ({Row}?),
}

local Db = {}
Db.__index = Db

local _instance: Db? = nil

function Db.new(): Db
    if _instance then
        return _instance
    end
    local self = setmetatable({}, Db)
    _instance = self
    self._localTables = {} :: { [string]: {Row} }
    self._serverTables = {} :: { [string]: {Row} }
    self._procedures = {} :: { [string]: string }
    return self
end

function Db:GetInstance(): Db
    return Db.new()
end

local function split(str: string, sep: string)
    local result = {} :: {string}
    for part in str:gmatch("[^"..sep.."]+") do
        table.insert(result, part)
    end
    return result
end

local function trim(s: string): string
    return s:match("^%s*(.-)%s*$") or ""
end

local function matchesCondition(row: Row, cond: string): boolean
    local field, op, val = cond:match("([%w_]+)%s*(=|!=|>=|<=|>|<)%s*(.+)")
    if not field then
        return false
    end
    if val:match("^'.*'$") or val:match('^".*"$') then
        val = val:sub(2, -2)
    else
        local num = tonumber(val)
        if num then val = num end
    end
    local lhs = row[field]
    local rhs = val
    if op == "=" then
        return lhs == rhs
    elseif op == "!=" or op == "<>" then
        return lhs ~= rhs
    elseif op == ">" then
        return type(lhs) == "number" and lhs > rhs
    elseif op == "<" then
        return type(lhs) == "number" and lhs < rhs
    elseif op == ">=" then
        return type(lhs) == "number" and lhs >= rhs
    elseif op == "<=" then
        return type(lhs) == "number" and lhs <= rhs
    end
    return false
end

function Db:Query(query: string): {Row}?
    local lastResult: {Row}? = nil
    for stmt in string.split(query, ";") do
        stmt = trim(stmt)
        if stmt ~= "" then
            local op = stmt:match("^(%a+)")
            if not op then
                error("Invalid statement: "..stmt)
            end
            op = op:upper()
            if op == "SELECT" then
                local sel, tblType, tblName, rest = stmt:match("^SELECT%s+(.+)%s+FROM%s+(Local)%.(%w+)%s*(.*)$")
                if not sel then
                    sel, tblType, tblName, rest = stmt:match("^SELECT%s+(.+)%s+FROM%s+(Server)%.(%w+)%s*(.*)$")
                end
                if sel then
                    local whereCond = nil
                    if rest then
                        whereCond = rest:match("^WHERE%s+(.+)")
                    end
                    if tblType == "Server" and not self._serverTables[tblName] then
                        local ds = DataStoreService:GetDataStore(tblName)
                        local ok, data = pcall(ds.GetAsync, ds, "data")
                        self._serverTables[tblName] = (ok and (data or {}) or {})
                    end
                    local tableData = (tblType == "Local") and self._localTables[tblName] or self._serverTables[tblName]
                    local rows = {} :: {Row}
                    if tableData then
                        for _, row in ipairs(tableData) do
                            if not whereCond or matchesCondition(row, whereCond) then
                                local resultRow = {}
                                if sel == "*" then
                                    for k,v in pairs(row) do
                                        resultRow[k] = v
                                    end
                                else
                                    for col in string.gmatch(sel, "[^,]+") do
                                        col = trim(col)
                                        resultRow[col] = row[col]
                                    end
                                end
                                table.insert(rows, resultRow)
                            end
                        end
                    end
                    lastResult = rows
                end
            elseif op == "INSERT" then
                local tblType, tblName, cols, vals = stmt:match("^INSERT%s+INTO%s+(Local)%.(%w+)%s*%(([^)]+)%)%s+VALUES%s*%(([^)]+)%)")
                if not cols then
                    tblType, tblName, cols, vals = stmt:match("^INSERT%s+INTO%s+(Server)%.(%w+)%s*%(([^)]+)%)%s+VALUES%s*%(([^)]+)%)")
                end
                if cols then
                    local columns = split(trim(cols), ",")
                    local values = split(trim(vals), ",")
                    local row = {} :: Row
                    for i,col in ipairs(columns) do
                        local v = trim(values[i])
                        if v:match("^'.*'$") or v:match('^".*"$') then
                            v = v:sub(2, -2)
                        else
                            local num = tonumber(v)
                            if num then v = num end
                        end
                        row[trim(col)] = v
                    end
                    local target = (tblType == "Local") and self._localTables or self._serverTables
                    if not target[tblName] then
                        target[tblName] = {}
                    end
                    table.insert(target[tblName], row)
                    if tblType == "Server" then
                        local ds = DataStoreService:GetDataStore(tblName)
                        pcall(ds.SetAsync, ds, "data", target[tblName])
                    end
                end
            elseif op == "UPDATE" then
                local tblType, tblName, setPart, whereCond = stmt:match("^UPDATE%s+(Local)%.(%w+)%s+SET%s+(.+)%s+WHERE%s+(.+)")
                if not tblType then
                    tblType, tblName, setPart, whereCond = stmt:match("^UPDATE%s+(Server)%.(%w+)%s+SET%s+(.+)%s+WHERE%s+(.+)")
                end
                if setPart then
                    local tableData = (tblType == "Local") and self._localTables[tblName] or self._serverTables[tblName]
                    if tableData then
                        for _, row in ipairs(tableData) do
                            if not whereCond or matchesCondition(row, whereCond) then
                                for assignment in string.gmatch(setPart, "[^,]+") do
                                    local col, val = assignment:match("([%w_]+)%s*=%s*(.+)")
                                    if col and val then
                                        val = trim(val)
                                        if val:match("^'.*'$") or val:match('^".*"$') then
                                            val = val:sub(2,-2)
                                        else
                                            local num = tonumber(val)
                                            if num then val = num end
                                        end
                                        row[col] = val
                                    end
                                end
                            end
                        end
                        if tblType == "Server" then
                            local ds = DataStoreService:GetDataStore(tblName)
                            pcall(ds.SetAsync, ds, "data", tableData)
                        end
                    end
                end
            elseif op == "DELETE" then
                local tblType, tblName, whereCond = stmt:match("^DELETE%s+FROM%s+(Local)%.(%w+)%s+WHERE%s+(.+)")
                if not tblType then
                    tblType, tblName, whereCond = stmt:match("^DELETE%s+FROM%s+(Server)%.(%w+)%s+WHERE%s+(.+)")
                end
                if whereCond then
                    local target = (tblType == "Local") and self._localTables or self._serverTables
                    local tableData = target[tblName] or {}
                    local newRows = {} :: {Row}
                    for _, row in ipairs(tableData) do
                        if not matchesCondition(row, whereCond) then
                            table.insert(newRows, row)
                        end
                    end
                    target[tblName] = newRows
                    if tblType == "Server" then
                        local ds = DataStoreService:GetDataStore(tblName)
                        pcall(ds.SetAsync, ds, "data", newRows)
                    end
                end
            end
        end
    end
    return lastResult
end

function Db:RegisterProcedure(name: string, sql: string)
    self._procedures[name] = sql
end

function Db:CallProcedure(name: string): {Row}?
    local sql = self._procedures[name]
    if not sql then
        error("Procedure not found: "..name)
    end
    return self:Query(sql)
end

return Db
