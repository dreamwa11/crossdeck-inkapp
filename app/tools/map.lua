-- Map Crawl: the grid (hatched squares are dark, dashed ones can be reached, walls and peaks
-- are black, where you stand is framed), the square tapped described under it, then a new
-- dungeon or new wilds. After the KOReader plugin's mapscreen.lua.

local ICONS = require("mapicons")
local Map = require("core.mapcrawl")
local Nav = require("nav")
local Rng = require("rng")
local Store = require("store")
local UI = require("ui")

local Screen = {}
Screen.__index = Screen

function Screen.new()
  local m = Store.read("map")
  if not Map.valid(m) then m = Map.new(0, Rng.seed()) end
  return setmetatable({ m = m, ix = m.x, iy = m.y }, Screen)
end

function Screen:changed()
  Store.write("map", self.m)
  Store.setStatus("map", Map.MODES[self.m.mode + 1] .. ", " .. Map.litCount(self.m) .. " seen")
  Nav.refresh()
end

-- A lit square is stepped onto (or, blocked, only described); a dark one next to you
-- is lit; anything else does nothing.
function Screen:tap(x, y)
  local lit = Map.lit(self.m, x, y)
  if not Map.tapAt(self.m, x, y) and not lit then return end
  self.ix, self.iy = x, y
  self:changed()
end

function Screen:start(mode)
  local function go()
    self.m = Map.new(mode, Rng.seed())
    self.ix, self.iy = self.m.x, self.m.y
    self:changed()
  end
  -- The map so far would be lost.
  if Map.litCount(self.m) > 1 then
    UI.ask(mode == 0 and "Start a new dungeon?" or "Start new wilds?", "START", go)
  else
    go()
  end
end

local CELL = 60

-- Slanted lines over the whole grid: what is dark. The rest is drawn over them.
local function hatch(c, x, y, w, h)
  for d = 10, w + h - 1, 10 do
    local x1, y1 = math.min(d, w), math.max(0, d - w)
    local x2, y2 = math.max(0, d - h), math.min(d, h)
    c:line(x + x1, y + y1, x + x2, y + y2)
  end
end

local function dashed(c, x, y)
  for k = 6, CELL - 14, 14 do
    c:line(x + k, y + 5, x + k + 7, y + 5, 2)
    c:line(x + k, y + CELL - 5, x + k + 7, y + CELL - 5, 2)
    c:line(x + 5, y + k, x + 5, y + k + 7, 2)
    c:line(x + CELL - 5, y + k, x + CELL - 5, y + k + 7, 2)
  end
end

function Screen:draw(c)
  local map, m, W = self.m, UI.MARGIN, c.W
  UI.header(c, "MAP CRAWL", Map.litCount(map) .. " explored")
  local gw, gh = CELL * Map.COLS, CELL * Map.ROWS
  local gx, gy = (W - gw) // 2, 84
  hatch(c, gx, gy, gw, gh)
  for r = 0, Map.ROWS - 1 do
    for col = 0, Map.COLS - 1 do
      local x, y = gx + col * CELL, gy + r * CELL
      if not Map.lit(map, col, r) then
        if Map.reachable(map, col, r) then
          c:paper(x, y, CELL, CELL)
          dashed(c, x, y)
        end
      elseif Map.blocked(map, col, r) then
        c:black(x, y, CELL, CELL)
      else
        c:paper(x, y, CELL, CELL)
        local icon = Map.kindOf(map.mode, Map.cellAt(map, col, r) - 1)[4]
        if icon then c:strokes(ICONS[icon], x + 12, y + 12, CELL - 24, 2) end
      end
      c:hot(x, y, CELL, CELL, function() self:tap(col, r) end)
      if col == map.x and r == map.y then c.defaultFocus = { x = x, y = y } end
    end
  end
  for col = 0, Map.COLS do c:line(gx + col * CELL, gy, gx + col * CELL, gy + gh) end
  for r = 0, Map.ROWS do c:line(gx, gy + r * CELL, gx + gw, gy + r * CELL) end
  c:stroke(gx - 2, gy - 2, gw + 5, gh + 5, 3)
  c:stroke(gx + map.x * CELL + 3, gy + map.y * CELL + 3, CELL - 5, CELL - 5, 4)
  -- The square described below, when it is not where you stand.
  local ix, iy = self.ix, self.iy
  if (ix ~= map.x or iy ~= map.y) and Map.lit(map, ix, iy) then
    local x, y = gx + ix * CELL + 6, gy + iy * CELL + 6
    if Map.blocked(map, ix, iy) then c:strokeWhite(x, y, CELL - 11, CELL - 11, 3) else c:stroke(x, y, CELL - 11, CELL - 11, 2) end
  end

  local by = gy + gh + 16
  UI.card(c, m, by, W - 2 * m, 124)
  if Map.lit(map, ix, iy) then
    local k = Map.kindOf(map.mode, Map.cellAt(map, ix, iy) - 1)
    c:text(m + 20, by + 20, W - 2 * m - 40, 34, k[1], UI.DISPLAY, { align = "left" })
    c:para(m + 20, by + 62, W - 2 * m - 40, 48, k[5][Map.detailAt(map, ix, iy) % Map.DETAILS + 1], UI.BUTTON,
      { align = "left", regular = true })
  end
  local here = c.defaultFocus
  UI.bottomBar(c, "NEW DUNGEON", function() self:start(0) end, "NEW WILDS", function() self:start(1) end, "plain")
  c.defaultFocus = here
end

return Screen
