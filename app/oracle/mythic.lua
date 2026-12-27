-- The oracle on Mythic GME 2e: the newest roll in a card, the Chaos Factor, the Fate Chart's
-- nine odds at it, and the way to scenes, events, the Meaning Tables (WORDS) and the two lists.
-- None of the book's art, layout or design is used. The rules are in core/mythic.lua, the
-- book's words in mythic/, under their own licence. After the KOReader plugin's mythicscreen.lua.

local Mythic = require("core.mythic")
local Nav = require("nav")
local UI = require("ui")
local rng = require("rng").roll

local M = {}

local LEFT, PLAIN = { align = "left" }, { align = "left", regular = true }
local ODDS = { "CERTAIN", "NEARLY CERT.", "VERY LIKELY", "LIKELY", "50/50", "UNLIKELY", "VERY UNLIKELY",
  "NEARLY IMP.", "IMPOSSIBLE" }

local function card(c, x, y, w, h, r)
  c:stroke(x, y, w, h, 2, 14)
  local ix, iw = x + 16, w - 32
  if not r then
    c:para(ix, y + h / 2 - 28, iw, nil, "Tap the odds to ask, or test your next scene.", UI.UI)
    return
  end
  local t = Mythic.title(r)
  c:text(ix, y + 9, iw, 22, Mythic.heading(r), UI.TILE, PLAIN)
  c:text(ix, y + 32, iw, 52, t, c:fit(t, iw, { UI.LARGE, UI.DISPLAY, UI.UI, UI.BUTTON }), LEFT)
  local by, bottom = y + 90, y + h - 34
  local body, focus, who, meaning = Mythic.body(r), Mythic.focus(r), Mythic.who(r), Mythic.meaning(r)
  if body ~= "" then by = by + c:para(ix, by, iw, bottom - by, body, UI.BUTTON, PLAIN) end
  if focus ~= "" then
    c:black(ix, by, iw, 2)
    c:text(ix, by + 7, iw, 26, focus, UI.BUTTON, LEFT)
    by = by + 34
  end
  if who ~= "" then
    c:text(ix, by, iw, 26, who, UI.BUTTON, PLAIN)
    by = by + 27
  end
  if meaning ~= "" then c:text(ix, by, iw, 30, meaning, c:fit(meaning, iw, { UI.UI, UI.BUTTON }), LEFT) end
  c:text(ix, y + h - 31, iw, 22, Mythic.meta(r), UI.TILE, PLAIN)
end

--- `s` is the Oracle's screen.
function M.draw(s, c)
  local state = s.myth
  local m, w, gap, keyH = UI.MARGIN, c.W - 2 * UI.MARGIN, 6, 52
  local last, before = Mythic.newest(state)
  local function rolls(fn, ...)
    local args = { ... }
    args[#args + 1] = rng
    return function()
      fn(state, table.unpack(args))
      s:changed()
    end
  end
  UI.header(c, "ORACLE", nil, { "MYTHIC", function() s:openOracles() end })
  -- From the bottom up; the card takes what is left.
  local barY = c.H - UI.BAR_H - 12
  local beforeY = barY - 34
  local toolY = beforeY - 4 - keyH
  local oddsY = toolY - 10 - 3 * keyH - 2 * gap
  local chaosY = oddsY - 10 - 48
  card(c, m, 78, w, chaosY - 10 - 78, last)

  if state.chaos > 1 then
    UI.key(c, m, chaosY, 64, 48, "-", false, rolls(Mythic.stepChaos, false), { UI.UI })
  end
  if state.chaos < Mythic.MAX_CHAOS then
    UI.key(c, m + w - 64, chaosY, 64, 48, "+", false, rolls(Mythic.stepChaos, true), { UI.UI })
  end
  c:text(m + 72, chaosY, w - 144, 48, "CHAOS " .. state.chaos, UI.UI)

  local ring
  local ow = (w - 2 * gap) // 3
  for i = 0, Mythic.ODDS - 1 do
    local x, y = m + i % 3 * (ow + gap), oddsY + i // 3 * (keyH + gap)
    c:stroke(x, y, ow, keyH, last and last.kind == Mythic.ASK and last.what == i and 4 or 2, 10)
    c:text(x + 4, y + 4, ow - 8, 22, ODDS[i + 1], UI.TILE, { regular = true })
    c:text(x + 4, y + 25, ow - 8, 24, Mythic.chanceOf(i, state.chaos) .. "%", UI.BUTTON)
    c:hot(x, y, ow, keyH, rolls(Mythic.ask, i))
    if not last and i == Mythic.EVEN then ring = { x = x, y = y } end
  end
  local tw = (w - 3 * gap) // 4
  for i, tool in ipairs({
    { "SCENE", rolls(Mythic.scene) }, { "EVENT", rolls(Mythic.event) },
    { "WORDS", function() Nav.push(M.words(s)) end }, { "LISTS", function() Nav.push(M.lists(s)) end },
  }) do
    UI.key(c, m + (i - 1) * (tw + gap), toolY, tw, keyH, tool[1], false, tool[2])
  end
  if before then
    c:text(m, beforeY, w, 28, Mythic.brief(before), UI.BUTTON, PLAIN)
    c:hot(m, beforeY, w, 28, function() s:openLog() end, true)
  end
  UI.bottomBar(c, "LOG", function() s:openLog() end, "AGAIN", function() s:again() end, last ~= nil)
  if ring then c.defaultFocus = ring end
end

-- ---- the Meaning Tables ----------------------------------------------------------

local Words = {}
Words.__index = Words

local A_PAGE = 16
local PAGES = math.ceil(Mythic.TABLES / A_PAGE)

function M.words(s) return setmetatable({ s = s, at = 0 }, Words) end

function Words:page(dir)
  self.at = (self.at + dir) % PAGES
  Nav.refresh()
end

function Words:draw(c)
  local m, w = UI.MARGIN, c.W - 2 * UI.MARGIN
  UI.header(c, "WORDS", self.at + 1 .. "/" .. PAGES)
  c:text(m, 76, w, 24, "Tap a Meaning Table for two words from it.", UI.TILE, PLAIN)
  local kw, step = (w - 8) // 2, 77
  for i = 0, A_PAGE - 1 do
    local n = self.at * A_PAGE + i
    if n < Mythic.TABLES then
      UI.key(c, m + i % 2 * (kw + 8), 106 + i // 2 * step, kw, step - 9, Mythic.tableKey(n), false, function()
        Mythic.words(self.s.myth, n, rng)
        self.s:save()
        Nav.pop() -- what was rolled shows on the oracle
      end)
    end
  end
  UI.bottomBar(c, "PREV", function() self:page(-1) end, "NEXT", function() self:page(1) end, true)
end

-- ---- the lists -------------------------------------------------------------------

-- which: the list shown. picked: a line, or nil. said: why a name was not added.
local Lists = {}
Lists.__index = Lists

local LINES = 10
local LIST_PAGES = math.ceil(Mythic.LINES / LINES)
local SAID = {
  full = "All 25 lines are taken.",
  thrice = "It is on the list three times, the most there can be.",
}

function M.lists(s) return setmetatable({ s = s, which = Mythic.THREADS, at = 0 }, Lists) end

function Lists:changed()
  self.s:save()
  Nav.refresh()
end

function Lists:turn(which, at)
  self.which, self.at, self.picked, self.said = which, at % LIST_PAGES, nil, nil
  Nav.refresh()
end

function Lists:page(dir) self:turn(self.which, self.at + dir) end

function Lists:add(name)
  local said, line = Mythic.add(self.s.myth, self.which, name)
  self.said, self.picked = SAID[said], nil
  if line then self.at = (line - 1) // LINES end
  self:changed()
end

function Lists:ask(line)
  local state, which = self.s.myth, self.which
  self.said = nil
  UI.askText(line and "Rename" or which == Mythic.THREADS and "New thread" or "New character",
    line and state.list[which][line] or "", function(name)
      if line then
        Mythic.rename(state, which, line, name)
        self:changed()
      else
        self:add(name)
      end
    end)
end

function Lists:tap(line)
  self.said = nil
  if self.s.myth.list[self.which][line] == "" then
    self.picked = nil
    return self:ask()
  end
  self.picked = self.picked ~= line and line or nil
  Nav.refresh()
end

function Lists:draw(c)
  local state, which = self.s.myth, self.which
  local m, w = UI.MARGIN, c.W - 2 * UI.MARGIN
  UI.header(c, "LISTS", nil, Mythic.count(state, which) > 0 and { "CLEAR", function()
    UI.ask("Clear the " .. Mythic.listName(which):lower() .. " list?", "CLEAR", function()
      Mythic.clearList(state, which)
      self:turn(which, 0)
      self:changed()
    end)
  end } or nil)
  local tab = (w - 8) // 2
  for i = 0, 1 do
    UI.key(c, m + i * (tab + 8), 78, tab, 48, Mythic.listName(i):upper() .. " " .. Mythic.count(state, i), i == which,
      function() self:turn(i, 0) end)
  end
  -- Ten of the 25 lines, in the sections of five the dice go by.
  local x, lw, step, h = m + 34, w - 34, 52, 46
  for i = 0, LINES - 1 do
    local line = self.at * LINES + i + 1
    if line <= Mythic.LINES then
      local y, name = 136 + i * step + (i >= Mythic.SECTION and 8 or 0), state.list[which][line]
      c:text(m, y, 30, h, tostring(line), UI.TILE, PLAIN)
      if name == "" then
        c:black(x, y + h - 3, lw, 2)
      else
        c:stroke(x, y, lw, h, line == self.picked and 4 or 2, 8)
        c:text(x + 14, y, lw - 28, h, name, UI.BUTTON, LEFT)
      end
      c:hot(x, y, lw, h, function() self:tap(line) end)
    end
  end
  -- Why a name was not added; what to do with the picked line; or the pages.
  local y = 672
  if self.said then
    c:para(m, y, w, 52, self.said, UI.BUTTON)
  elseif self.picked then
    local line = self.picked
    UI.row(c, m, y, w, 48, 8, {
      { label = "RENAME", fn = function() self:ask(line) end },
      { label = "COPY", fn = function() self:add(state.list[which][line]) end },
      { label = "REMOVE", fn = function()
        Mythic.remove(state, which, line)
        self.picked = nil
        self:changed()
      end },
    })
  else
    local first = self.at * LINES + 1
    UI.key(c, m, y, 64, 48, "<", false, function() self:page(-1) end)
    c:text(m + 72, y, w - 144, 48, "LINES " .. first .. " TO " .. math.min(first + LINES - 1, Mythic.LINES), UI.BUTTON)
    UI.key(c, m + w - 64, y, 64, 48, ">", false, function() self:page(1) end)
  end
  UI.bottomBar(c, "ROLL", function()
    if Mythic.pickLine(state, which, rng) then
      self.s:save()
      Nav.pop() -- what was rolled shows on the oracle
    end
  end, "ADD", function() self:ask() end, true)
end

return M
