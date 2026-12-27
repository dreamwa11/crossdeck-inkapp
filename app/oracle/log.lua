-- The Oracle's log: every oracle's readings, My tables' rolls and Mythic's, newest first and
-- in full, a page at a time, over the credits the licences ask for where the tables are used.

local Files = require("files")
local MyTables = require("core.mytables")
local Nav = require("nav")
local Oracle = require("core.oracle")
local UI = require("ui")

local Log = {}
Log.__index = Log

local LEFT, PLAIN = { align = "left" }, { align = "left", regular = true }
local HEAD, LINE, GAP = 28, 23, 14

function Log.new(oracle) return setmetatable({ s = oracle, at = 0 }, Log) end

local function credit(s)
  if s.options.mythic then
    return { "Mythic Game Master Emulator Second Edition", "by Tana Pigeon, Word Mill Games, CC BY-NC 4.0",
      "www.wordmillgames.com. This app is unofficial." }
  end
  if s.options.mine then return { "Your own tables, from " .. Files.folder() } end
  if s.o.genre == Oracle.ONEPAGE then return { "One Page Solo Engine by Karl Hendricks, CC BY-SA 4.0" } end
  if s.o.genre == Oracle.RECLUSE then return { "Recluse by Graven Utterance, CC BY 4.0" } end
  return { "Oracle tables: Ironsworn by Shawn Tomkin, CC BY 4.0" }
end

-- An entry in words: its first line, what is under it, and the dice.
local function words(c, e, w)
  if e.mythic then
    local Mythic, r = require("core.mythic"), e.mythic
    return Mythic.heading(r) .. "  " .. Mythic.title(r), Mythic.detail(r), Mythic.meta(r)
  elseif e.roll then
    local r, line = e.roll, MyTables.brief(e.roll)
    if c:textWidth(line, UI.BUTTON) <= w then return line, MyTables.body(r), MyTables.meta(r) end
    local b = MyTables.body(r)
    return r.table, MyTables.title(r) .. (b ~= "" and "\n" .. b or ""), MyTables.meta(r)
  end
  local r = e.reading
  local t = Oracle.title(r)
  if Oracle.isEngine(r.genre) or Oracle.named(r) or r.kind == 0 then t = Oracle.kindName(r) .. "  " .. t end
  return t, Oracle.body(r), Oracle.meta(r)
end

local function height(c, e, w)
  local _, b, meta = words(c, e, w)
  return HEAD + (b ~= "" and c:height(b, w, UI.TILE, PLAIN) or 0) + (meta ~= "" and LINE or 0) + GAP
end

function Log:page(dir)
  self.at = self.at + dir
  Nav.refresh()
end

function Log:draw(c)
  local s, m, w = self.s, UI.MARGIN, c.W - 2 * UI.MARGIN
  local credits = credit(s)
  local foot, top = c.H - UI.BAR_H - 12 - 10 - 22 * #credits, 82
  if not self.starts then
    -- Once a visit: it measures everything kept.
    pcall(function() ctx.budget:extend() end)
    self.entries = MyTables.merged(s.o.log, s.rolls, s.myth and s.myth.log)
    self.starts = UI.paginate(#self.entries, foot - 8 - top, function(i) return height(c, self.entries[i], w) end)
  end
  local pages = #self.starts
  self.at = self.at % math.max(1, pages)
  UI.header(c, "ORACLE LOG", pages > 1 and self.at + 1 .. "/" .. pages or nil)
  if pages == 0 then
    c:para(m + 20, 280, w - 40, nil, "Nothing yet. Ask, or roll on a table.", UI.UI)
  else
    local y = top
    for i = self.starts[self.at + 1], (self.starts[self.at + 2] or #self.entries + 1) - 1 do
      local t, b, meta = words(c, self.entries[i], w)
      c:text(m, y, w, HEAD - 2, t, UI.BUTTON, LEFT)
      y = y + HEAD
      if b ~= "" then y = y + c:para(m, y, w, foot - y, b, UI.TILE, PLAIN) end
      if meta ~= "" then
        c:text(m, y, w, LINE, meta, UI.TILE, PLAIN)
        y = y + LINE
      end
      y = y + GAP
      c:black(m, y - GAP // 2 - 1, w, 1)
    end
  end
  for i, l in ipairs(credits) do c:text(m, foot + (i - 1) * 22, w, 22, l, UI.TILE, { regular = true }) end
  local function clear()
    if pages == 0 then return end
    UI.ask("Clear the oracle's log?", "CLEAR", function()
      s.o.log, s.rolls, self.starts = {}, {}, nil
      if s.myth then s.myth.log = {} end
      s:changed()
    end)
  end
  if pages > 1 then
    UI.bottomBar(c, "CLEAR", clear, self.at + 1 < pages and "NEXT" or "FIRST", function() self:page(1) end, true)
  else
    UI.bottomBar(c, "CLEAR", clear, "DONE", Nav.pop, true)
  end
end

return Log
