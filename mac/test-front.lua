-- Prints whether the plugin thinks Resolve is in front, using its own code.
-- Usage: luajit test-front.lua DavinciSafeZones.lua <name to treat as Resolve>
local source = io.open(arg[1]):read("*a")
local function part(from, to) return source:sub(source:find(from, 1, true), source:find(to, 1, true) - 1) end
local code = "local ffi, cf, cg = require('ffi')\n" .. part("local function MacInFront", "local function ResolveInFront")
    .. part("local function StartMac", "local function Condition") .. "StartMac() return MacInFront()"
print(assert(loadstring((code:gsub('"Resolve"', '"' .. arg[2] .. '"'))))())
