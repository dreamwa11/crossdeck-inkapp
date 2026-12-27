-- What each tool's rules and tables take in memory. Usage: .lua/lua32 tests/memory.lua APP_DIR
local app = arg[1]
package.searchers = { package.searchers[1], function(name)
  local f, err = loadfile(app .. "/" .. name:gsub("%.", "/") .. ".lua", "bt")
  return f or err
end }
local function used() collectgarbage() collectgarbage() return collectgarbage("count") end
local base = used()
local tools = {
  { "Cards, Tarot", "core.cards" }, { "Dice", "core.dice", "core.dicelog" }, { "Clocks", "core.clocks" },
  { "Hit Points", "core.hitpoints" }, { "Turns", "core.turns" }, { "Prompts", "core.bit", "core.prompts" },
  { "Map Crawl", "core.mapcrawl" }, { "Oracle", "core.engines", "core.oracle_tables", "core.oracle" },
  { "My tables", "core.mytables" }, { "Mythic", "mythic.mythictext", "core.mythic" },
}
local before = base
for _, t in ipairs(tools) do
  local peak = 0
  for i = 2, #t do require(t[i]) peak = math.max(peak, collectgarbage("count") - before) end
  local now = used()
  print(string.format("%-14s %6.1f KB kept, %6.1f KB while loading", t[1], now - before, peak))
  before = now
end
print(string.format("%-14s %6.1f KB (Lua itself %.1f KB)", "All of it", before - base, base))
