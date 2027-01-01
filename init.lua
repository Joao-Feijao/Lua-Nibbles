local path = ...
local V <const> = _VERSION
local require <const> = require

if V == "Lua 5.4" or V == "Lua 5.5" then
    return require(path..".nibbles54")
else
    error("unsupported lua version: "..tostring(V).." (supported versions: 5.4 and 5.5)", 2)
end