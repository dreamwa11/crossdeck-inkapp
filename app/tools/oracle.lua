-- The Oracle: the newest reading in a card, a row of odds to ask at, a grid of tables to
-- roll on, the last two readings, then back, log and again. The key in the header opens the
-- list of oracles; My tables is one of them (oracle/mytables.lua), and Mythic GME 2e another
-- (oracle/mythic.lua). After the KOReader plugin's oraclescreen.lua.

require("core.oracle_tables") -- the largest first, while there is most room
require("memory").clear()
local Engines = require("core.engines")
local Memory = require("memory")
local MyTables = require("core.mytables")
local Nav = require("nav")
local Oracle = require("core.oracle")
local Store = require("store")
local UI = require("ui")
local rng = require("rng").roll

local Screen = {}
Screen.__index = Screen

-- Mythic's words are 90 KB: read only by those who use it, or have it in their log.
local seen
local function Mythic()
  if not seen then
    Memory.clear()
    seen = require("core.mythic")
    Memory.clear()
  end
  return seen
end

local GENRE = { "FANTASY", "SCI-FI", "MYSTERY", "ONE PAGE", "RECLUSE" }
-- The Ironsworn genres' tables, in grid order.
local TABLES = { 1, 2, 7, 3, 4, 8, 5, 6, 9 } -- spark detail twist / person place clue / danger chance fight
local OPSE_FIRST = 2 -- SCENE: the One Page Solo Engine's grid runs SCENE .. HEX

function Screen.new()
  local s = setmetatable({}, Screen)
  local saved = Store.read("oracle")
  if type(saved) ~= "table" then saved = {} end
  local o = Oracle.new()
  for _, r in ipairs(type(saved.log) == "table" and saved.log or {}) do
    if Oracle.valid(r) then o.log[#o.log + 1] = r end
  end
  if type(saved.odds) == "number" and saved.odds >= 0 and saved.odds <= 4 then o.odds = saved.odds end
  if type(saved.genre) == "number" and saved.genre >= 0 and saved.genre <= 4 then o.genre = saved.genre end
  s.o, s.rolls, s.options = o, MyTables.validLog(saved.rolls), MyTables.readOptions(saved.options)
  s.mythicText = Store.readText("mythic")
  if s.mythicText and s.mythicText:find("\nroll ") then s:mythic() end
  -- The oracle in use may have been turned off; then the next one that shows is.
  s:use(MyTables.visible(s.options, s:current()))
  return s
end

--- Mythic's lists, Chaos Factor and log, read when first asked for.
function Screen:mythic()
  if not self.myth then self.myth = Mythic().parse(self.mythicText) end
  return self.myth
end

function Screen:save()
  Store.write("oracle", { odds = self.o.odds, genre = self.o.genre, log = self.o.log, rolls = self.rolls,
    options = self.options })
  if self.myth then Store.writeText("mythic", Mythic().serialize(self.myth)) end
  local last = self.o.log[#self.o.log]
  Store.setStatus("oracle", self.options.mythic and "Mythic GME 2e"
    or self.options.mine and (self.options.table ~= "" and self.options.table or "My tables")
    or last and Oracle.title(last) or "Ask a question")
end

function Screen:changed()
  self:save()
  Nav.refresh()
end

-- ---- which oracle ----------------------------------------------------------------

--- As MyTables.ORACLES numbers them.
function Screen:current() return MyTables.inUse(self.options, self.o.genre) end

function Screen:use(which)
  self.focus, self.tablePage = nil, nil
  self.options.mine = which == MyTables.MINE
  self.options.mythic = which == MyTables.MYTHIC
  if which == MyTables.MINE then
    self:tables()
  elseif which == MyTables.MYTHIC then
    self:mythic()
  else
    self.o.genre = which - 1
  end
end

--- The tables in the user's files, read once a visit.
function Screen:tables()
  if not self.library then self.library, self.skipped = require("oracle.mytables").read() end
  return self.library
end

-- ---- what the keys do ------------------------------------------------------------

--- A built-in oracle answered: the other two know how many readings came after theirs.
function Screen:answered()
  MyTables.readingLogged(self.rolls)
  if self.myth then Mythic().readingLogged(self.myth) end
  self:changed()
end

function Screen:ask(i)
  local o = self.o
  if o.genre == Oracle.ONEPAGE then
    Oracle.consultOpse(o, rng, i == 3 and 1 or 0, i) -- the fourth is HOW
  elseif o.genre == Oracle.RECLUSE then
    Oracle.consultRecluse(o, rng, i)
  else
    o.odds = i
    Oracle.consult(o, rng, 0)
  end
  self:answered()
end

function Screen:consult(kind)
  if self.o.genre == Oracle.ONEPAGE then
    Oracle.consultOpse(self.o, rng, kind, 1)
  else
    Oracle.consult(self.o, rng, kind)
  end
  self:answered()
end

function Screen:rollOn(index)
  local t = self.library.table[index]
  MyTables.add(self.rolls, MyTables.look(t, MyTables.rollNumber(t, rng)))
  if self.myth then Mythic().rollLogged(self.myth) end
  self.options.file, self.options.table = self.library.file[t.file], t.name
  self:changed()
end

--- The last reading again, from its own oracle.
function Screen:again()
  local o = self.o
  if self.options.mine then
    local index = MyTables.find(self.library, self.options.file, self.options.table)
    self.tablePage = nil
    if index then self:rollOn(index) end
    return
  elseif self.options.mythic then
    Mythic().again(self.myth, rng)
    return self:changed()
  end
  local last = o.log[#o.log]
  if not last then return end
  if last.genre == Oracle.ONEPAGE then
    Oracle.consultOpse(o, rng, last.kind, last.odds)
  elseif last.genre == Oracle.RECLUSE then
    Oracle.consultRecluse(o, rng, last.odds)
  else
    local now = o.genre
    o.genre = last.genre
    Oracle.consult(o, rng, last.kind)
    o.genre = now
  end
  self:answered()
end

function Screen:openLog() Nav.push(require("oracle.log").new(self)) end
function Screen:openOracles() Nav.push(require("oracle.list").new(self)) end

function Screen:page(dir)
  if self.options.mine and (self.pages or 1) > 1 then
    self.tablePage = (self.shownPage - 1 + dir) % self.pages + 1
    Nav.refresh()
  end
end

-- ---- drawing ---------------------------------------------------------------------

local LEFT, PLAIN = { align = "left" }, { align = "left", regular = true }

-- The newest reading: its title large, the sentence, the dice under it.
local function readingCard(c, x, y, w, h, o)
  c:stroke(x, y, w, h, 2, 14)
  local ix, iw, last = x + 16, w - 32, o.log[#o.log]
  if not last then
    c:para(ix, y + h / 2 - 28, iw, nil, "Ask a question, or roll on a table.", UI.UI)
    return
  end
  local t, b, meta = Oracle.title(last), Oracle.body(last), Oracle.meta(last)
  if Oracle.named(last) or (Oracle.isEngine(last.genre) and last.kind ~= 0) then
    c:text(ix, y + 10, iw, 22, Oracle.kindName(last), UI.TILE, PLAIN)
  end
  local top
  local size = c:fit(t, iw, { UI.LARGE, UI.DISPLAY, UI.UI })
  if c:textWidth(t, size) <= iw then
    c:text(ix, y + 36, iw, 56, t, size, LEFT)
    top = y + 102
  else
    top = y + 42 + c:para(ix, y + 38, iw, 54, t, UI.UI, LEFT)
  end
  local room = y + h - (meta ~= "" and 40 or 12) - top
  if b ~= "" then
    local z = c:height(b, iw, UI.UI, PLAIN) <= room and UI.UI or UI.BUTTON
    c:para(ix, top, iw, room, b, z, PLAIN)
  end
  c:text(ix, y + h - 32, iw, 22, meta, UI.TILE, PLAIN)
end

local GAP = 8

function Screen:draw(c)
  if self.options.mythic then return require("oracle.mythic").draw(self, c) end
  if self.options.mine then return require("oracle.mytables").draw(self, c) end
  local o, m, w = self.o, UI.MARGIN, c.W - 2 * UI.MARGIN
  local last = o.log[#o.log]
  UI.header(c, "ORACLE", nil, { GENRE[o.genre + 1], function() self:openOracles() end })

  -- From the bottom up: the last two, the grid, the odds; the card takes what is left.
  local barY = c.H - UI.BAR_H - 12
  local onepage, recluse = o.genre == Oracle.ONEPAGE, o.genre == Oracle.RECLUSE
  local rows, rowH = onepage and 4 or 3, 46
  local gridH = rows * rowH + (rows - 1) * GAP
  local recent = barY - 62
  local grid = (onepage and barY - 12 or recent - 8) - gridH
  local odds = grid - 30 - 54
  readingCard(c, m, UI.HEADER_H + 12, w, odds - 40 - UI.HEADER_H - 12, o)
  UI.label(c, odds - 30, "ASK")
  UI.label(c, grid - 28, recluse and "HOW IT READS" or "ROLL")

  local keys = {}
  local names = onepage and { Engines.OPSE_ODDS[1], Engines.OPSE_ODDS[2], Engines.OPSE_ODDS[3], "HOW" }
    or recluse and Engines.RECLUSE_ODDS or Oracle.ODDS_SHORT
  for i, name in ipairs(names) do
    local k, on = i - 1, nil
    if onepage then
      on = last and last.genre == Oracle.ONEPAGE
        and (k == 3 and last.kind == 1 or k < 3 and last.kind == 0 and last.odds == k)
    elseif recluse then
      on = last and last.genre == Oracle.RECLUSE and last.odds == k
    else
      on = last and o.odds == k
    end
    keys[i] = { label = name, under = not onepage and not recluse and Oracle.CHANCE[i] .. "%" or nil, on = on,
      fn = function() self:ask(k) end }
  end
  UI.row(c, m, odds, w, 54, GAP - 2, keys)

  local gw = (w - 2 * GAP) // 3
  local function key(i, kind, name)
    UI.key(c, m + i % 3 * (gw + GAP), grid + i // 3 * (rowH + GAP), gw, rowH, name, false,
      function() self:consult(kind) end)
  end
  if onepage then
    for k = OPSE_FIRST, Engines.OPSE_KINDS - 1 do key(k - OPSE_FIRST, k, Engines.OPSE[k + 1]) end
  elseif recluse then
    c:para(m, grid + 4, w, gridH, "White over black is yes, black over white is no. Both 4 or more: and. "
      .. "Both 3 or less: but. Equal dice: the question is wrong.", UI.BUTTON, PLAIN)
  else
    for i, kind in ipairs(TABLES) do key(i - 1, kind, Oracle.KINDS[kind + 1]) end
  end

  if not onepage then
    for i = 1, 2 do
      local r = o.log[#o.log - i]
      if r then c:text(m, recent + (i - 1) * 27, w, 27, Oracle.brief(r), UI.BUTTON, PLAIN) end
    end
    if #o.log > 1 then c:hot(m, recent, w, 54, function() self:openLog() end, true) end
  end
  UI.bottomBar(c, "LOG", function() self:openLog() end, "AGAIN", function() self:again() end, last ~= nil)
end

return Screen
