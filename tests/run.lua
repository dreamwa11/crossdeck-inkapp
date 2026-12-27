-- Runs one of crossdeck-koreader's own test scripts on this app's copy of the
-- rules. The scripts say require("crossdeck/dice") for luajit; here that finds
-- app/core/dice.lua. Usage: lua run.lua APP_DIR (SCRIPT.lua [ARG ...] | -e CODE)
local app = table.remove(arg, 1)
package.searchers = { package.searchers[1], function(name)
  local path = name == "bit" and "core/bit" or name:gsub("%.", "/"):gsub("^crossdeck/", "core/")
  local f, err = loadfile(app .. "/" .. path .. ".lua")
  return f or err
end }
unpack = table.unpack
local script = table.remove(arg, 1)
arg[0] = script
if script == "-e" then
  assert(load(arg[1]))()
else
  local f = assert(io.open(script, "rb"))
  local text = f:read("a")
  f:close()
  -- The scripts' own dice, x * 16807 % 2147483647, need 64-bit numbers. This is
  -- the same sequence without ever passing 2^31 (Schrage's method).
  text = text:gsub("x = x %* 16807 %% 2147483647", "x = NEXT(x)")
  function NEXT(x)
    x = 16807 * (x % 127773) - 2836 * (x // 127773)
    return x > 0 and x or x + 2147483647
  end
  assert(load(text, "@" .. script))()
end
