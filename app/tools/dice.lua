-- Dice: a row of die kinds to add, the total, the tray (tap a die to take it
-- away), the rolls before it with what every die came up, then back, clear and
-- roll. The row's last key opens More dice; LOG all the rolls kept; TOTAL turns the
-- adding-up off and shows each kind of die by itself. After the KOReader plugin's
-- dicescreen.lua and CrossDeck's TabletopScreens.cpp.

local Dice = require("core.dice")
local DiceLog = require("core.dicelog")
local Nav = require("nav")
local Store = require("store")
local UI = require("ui")
local rng = require("rng").roll

local Screen, More, Log = {}, {}, {}
Screen.__index, More.__index, Log.__index = Screen, More, Log

-- The saved state, shared by the three screens.
local state

local function load()
  local s = Store.read("dice")
  if type(s) ~= "table" then s = {} end
  state = { total = s.total ~= false, log = DiceLog.parse(Store.readText("dicelog")) }
  state.dice, state.size = Dice.fromSave(s.row, s.more)
end

local function status()
  local d = state.dice
  if d.rolled then
    -- "Last roll: 15", or only "19 | +2 | 64": a tile is narrow.
    local one = state.total and #Dice.parts(d, true) == 1
    return (one and "Last roll: " or "") .. Dice.result(d, state.total)
  end
  return #d.pick > 0 and "Ready to roll" or "No dice picked"
end

local function changed()
  local row, more = Dice.toSave(state.dice, state.size)
  Store.write("dice", { row = row, more = more, total = state.total })
  Store.writeText("dicelog", DiceLog.serialize(state.log))
  Store.setStatus("dice", status())
  Nav.refresh()
end

local function clear()
  Dice.clear(state.dice)
  changed()
end

local function roll()
  if #state.dice.pick == 0 then return end
  Dice.roll(state.dice, rng)
  DiceLog.add(state.log, state.dice)
  changed()
end

-- A die with a number in it: a square for the two read off six-sided dice, a
-- circle for any size without a shape of its own.
local function die(c, x, y, size, kind, text)
  local own = Dice.NAMES[kind + 1]
  c:die(own or Dice.addsUp(kind) and "d100" or "d6", x, y, size)
  -- The triangle's middle sits low.
  local drop = kind == 0 and size * 0.13 or 0
  local z = c:fit(text, size * (kind == 0 and 0.46 or 0.74),
    size >= 80 and { UI.DISPLAY, UI.UI, UI.BUTTON } or { UI.UI, UI.BUTTON })
  c:text(x, y + drop, size, size, text, z)
end

-- On one line if it fits, or as small as it goes over several.
local function lineOrPara(c, x, y, w, h, text, sizes, regular, lines)
  local z = c:fit(text, w, sizes, regular)
  if c:textWidth(text, z, regular) <= w then
    c:text(x, y, w, h, text, z, { regular = regular })
  else
    c:para(x, y, w, 23 * lines, text, UI.TILE, { regular = true })
  end
end

-- A roll in its parts, each one's values over its name, a rule between them, as
-- large as the row lets them be.
local function groups(c, d, totals)
  local room = c.W - 2 * UI.MARGIN
  local parts = Dice.parts(d, totals, "  ")
  local all, gap, size
  -- At each size the names in full, then "9 dice" for the total's.
  local function measure(want, short)
    size, gap = want, want >= UI.DISPLAY and 40 or want >= UI.UI and 24 or 14
    all = gap * (#parts - 1)
    for _, p in ipairs(parts) do
      p.label = short and p.count and p.count .. " dice" or p.name
      p.w = math.max(c:textWidth(p.value, size), c:textWidth(p.label, UI.TILE, true)) + 2
      all = all + p.w
    end
    return all <= room
  end
  for _, want in ipairs({ UI.LARGE, UI.DISPLAY, UI.UI, UI.BUTTON }) do
    if measure(want) or parts[1].count and measure(want, true) then break end
  end
  if all > room then
    -- Too many kinds for a row: as a sentence.
    local said = {}
    for i, p in ipairs(Dice.parts(d, totals)) do said[i] = p.name .. " = " .. p.value end
    c:para(UI.MARGIN, 198, room, 96, table.concat(said, ",  "), UI.TILE, { regular = true })
    return
  end
  local x = (c.W - all) / 2
  for i, p in ipairs(parts) do
    if i > 1 then
      c:black(x + gap / 2 - 1, 206, 2, 82)
      x = x + gap
    end
    c:text(x, 196, p.w, 70, p.value, size)
    c:text(x, 266, p.w, 26, p.label, UI.TILE, { regular = true })
    x = x + p.w
  end
end

-- How many dice of a kind are in the tray, on the corner of its key.
local function countDot(c, x, y, w, count)
  if count == 0 then return end
  local cx, cy = math.floor(x + w - 7), math.floor(y + 4)
  c.g:circle(cx, cy, 14, UI.PAPER)
  c.g:circle(cx, cy, 14, { line_width = 2 })
  c:text(cx - 14, cy - 14, 28, 28, tostring(count), UI.TILE)
end

-- One roll of the log: its total large, then the dice it was over what each came
-- up. Without totals the faces are what is large.
local ROLL_H, ROLL_TEXT = 66, 58 -- a row, and what of it is written on
local FACES = { UI.DISPLAY, UI.UI, UI.BUTTON }

local function row(c, r, x, y, width, totals)
  local f, faces, total = Dice.formula(r), Dice.grouped(r), Dice.result(r, true)
  -- Two spaces between faces, so that 4 5 is not read as 45, where they fit.
  local wide = faces:gsub(" ", "  "):gsub("  |  ", " | ")
  local left = { align = "left" }
  local plain = { align = "left", regular = true }
  -- A total in parts, "9 | +2 | 35", may take up to half the row.
  local tw = totals and math.max(72, math.min(width // 2, c:textWidth(total, UI.UI) + 14)) or 0
  if c:textWidth(f, UI.TILE, true) > width - tw then f = f:gsub(" ", "") end
  if totals then
    c:text(x, y, tw - 10, 56, total, c:fit(total, tw - 10, { UI.DISPLAY, UI.UI, UI.BUTTON }), left)
    c:text(x + tw, y + 3, width - tw, 24, f, UI.TILE, plain)
    if c:textWidth(wide, UI.BUTTON) <= width - tw then faces = wide end
    c:text(x + tw, y + 29, width - tw, 26, faces, UI.BUTTON, left)
  else
    if c:textWidth(wide, UI.BUTTON) <= width then faces = wide end
    c:text(x, y, width, 34, faces, c:fit(faces, width, FACES), left)
    c:text(x, y + 33, width, 24, f, UI.TILE, plain)
  end
end

-- ---- the screen ------------------------------------------------------------------

function Screen.new()
  load()
  return setmetatable({}, Screen)
end

-- The page button rolls, so a roll takes no aiming.
function Screen:page(dir) if dir > 0 then roll() end end

function Screen:draw(c)
  local d, log, total = state.dice, state.log, state.total
  local m, W, H = UI.MARGIN, c.W, c.H
  UI.header(c, "DICE", nil, { total and "TOTAL ON" or "TOTAL OFF", function()
    state.total = not total
    changed()
  end })

  -- The kinds: tap to add one. The last key has the rest.
  local counts = Dice.counts(d)
  local keys = #Dice.NAMES + 1
  local kw, kh, ky = 51, 86, 88
  local gap = (W - 2 * m - keys * kw) / (keys - 1)
  local more = #d.pick
  for k = 0, keys - 1 do
    local x, name = m + k * (kw + gap), Dice.NAMES[k + 1]
    c:stroke(x, ky, kw, kh, 2, 10)
    if name then
      c:die(name, x + (kw - 38) / 2, ky + 13, 38)
    else
      c:text(x, ky + 8, kw, 46, "+", UI.DISPLAY)
    end
    c:text(x, ky + 56, kw, 26, name or "more", UI.TILE, { regular = true })
    countDot(c, x, ky, kw, name and counts[k] or more)
    more = more - counts[k]
    c:hot(x, ky, kw, kh, function()
      if not name then
        Nav.push(setmetatable({}, More))
      elseif Dice.add(d, k) then
        changed()
      end
    end)
  end

  -- The total and what made it.
  local f, room = Dice.formula(d), W - 2 * m
  if #d.pick == 0 then
    c:text(m, 204, room, 50, "Pick some dice", UI.DISPLAY)
    c:text(m, 260, room, 26, "Tap a die above to add it", UI.BUTTON, { regular = true })
  elseif d.rolled and (not total or #Dice.parts(d, true) > 1) then
    groups(c, d, total)
  elseif d.rolled then
    c:text(m, 192, room, 72, Dice.result(d, true), UI.LARGE)
    lineOrPara(c, m, 266, room, 26, f, { UI.BUTTON }, true, 2)
  else
    lineOrPara(c, m, 200, room, 54, f, { UI.DISPLAY, UI.UI, UI.BUTTON }, false, 3)
    c:text(m, 266, room, 26, "Tap ROLL", UI.BUTTON, { regular = true })
  end

  -- The tray, four to a row at CrossDeck's size, or six smaller ones when they
  -- would not leave room for the newest earlier roll. A shape says which of the row's
  -- dice it is; the others say it in words, underneath.
  local limit = H - UI.BAR_H - 12 - 8
  local top = 306
  local bottom = #log > 0 and limit - ROLL_TEXT - 10 or limit - 4
  local n, perRow, size, step = #d.pick, 4, 92, 16
  local rows, under = math.ceil(n / perRow), 0
  for _, kind in ipairs(d.pick) do
    if not Dice.NAMES[kind + 1] then under = 20 end
  end
  local down = math.max(step, under + 4)
  if rows * size + (rows - 1) * down + under > bottom - top then
    perRow, step, size = 6, 8, 68
    rows = math.ceil(n / perRow)
  end
  for i = 1, n do
    local r, col = (i - 1) // perRow, (i - 1) % perRow
    local inRow = math.min(perRow, n - r * perRow)
    local x = (W - inRow * size - (inRow - 1) * step) / 2 + col * (size + step)
    local y = top + r * (size + down)
    die(c, x, y, size, d.pick[i], d.rolled and d.value[i] and Dice.face(d.pick[i], d.value[i]) or "?")
    if not Dice.NAMES[d.pick[i] + 1] then
      c:text(x - 4, y + size, size + 8, 18, Dice.name(d.pick[i]), UI.TILE, { regular = true })
    end
    c:hot(x, y, size, size, function()
      Dice.remove(d, i)
      changed()
    end)
  end

  -- The rolls before this one, as many as there is room for, and the way to all.
  if #log > 0 then
    local lw = 72
    local y = top + rows * (size + down)
    local i = #log - (DiceLog.onTable(log, d) and 1 or 0)
    if y + 28 + ROLL_TEXT <= limit then
      if i > 0 then c:text(m, y, 200, 24, "EARLIER", UI.TILE, { align = "left", regular = true }) end
      y = y + 28
    end
    UI.key(c, W - m - lw, y + 3, lw, 48, "LOG", false, function() Nav.push(setmetatable({ at = 0 }, Log)) end)
    local width = room - lw - 12
    while i > 0 and y + ROLL_TEXT <= limit do
      row(c, log[i], m, y, width, total)
      if i > 1 and y + ROLL_H + ROLL_TEXT <= limit then c:black(m, y + 60, width, 1) end
      i, y, width = i - 1, y + ROLL_H, room
    end
  end

  UI.bottomBar(c, "CLEAR", clear, "ROLL", roll, n > 0)
end

-- ---- more dice -------------------------------------------------------------------

local KEYS = {
  { Dice.of(2), "a coin" }, { Dice.of(3) }, { Dice.of(5) }, { Dice.of(7) },
  { Dice.of(24) }, { Dice.of(30) }, { Dice.FATE, "-, 0 or +" }, { Dice.D66, "11 to 66" },
}

function More:draw(c)
  local d = state.dice
  local m, room = UI.MARGIN, c.W - 2 * UI.MARGIN
  local full = #d.pick >= Dice.MAX
  local function add(kind)
    return function() if Dice.add(d, kind) then changed() end end
  end
  UI.header(c, "MORE DICE")
  lineOrPara(c, m, 84, room, 40, #d.pick > 0 and Dice.formula(d) or "The tray is empty",
    { UI.UI, UI.BUTTON }, false, 2)

  local counts, gap = Dice.counts(d), 12
  local kw, kh, top = (room - 3 * gap) // 4, 84, 144
  for i, k in ipairs(KEYS) do
    local x, y = m + (i - 1) % 4 * (kw + gap), top + (i - 1) // 4 * (kh + 14)
    c:stroke(x, y, kw, kh, 2, 10)
    c:text(x, k[2] and y + 12 or y, kw, k[2] and 34 or kh, Dice.name(k[1]), UI.UI)
    if k[2] then c:text(x + 4, y + 48, kw - 8, 24, k[2], UI.TILE, { regular = true }) end
    countDot(c, x, y, kw, counts[k[1]])
    c:hot(x, y, kw, kh, add(k[1]))
  end

  -- Any other size.
  local y = top + 2 * kh + 14 + 26
  c:black(m, y, room, 2)
  c:text(m, y + 14, room, 26, "ANY OTHER DIE, d2 to d1000", UI.TILE, { align = "left" })
  local name = Dice.name(Dice.of(state.size))
  c:text(m, y + 42, room, 74, name, UI.LARGE)
  local sw, sy = (room - 5 * 8) // 6, y + 124
  for i, by in ipairs({ -100, -10, -1, 1, 10, 100 }) do
    UI.key(c, m + (i - 1) * (sw + 8), sy, sw, 56, (by > 0 and "+" or "") .. by, false, function()
      state.size = Dice.resize(state.size, by)
      changed()
    end)
  end
  if full then
    UI.keyOff(c, m, sy + 70, room, 56, "ADD " .. name, { UI.UI })
  else
    UI.key(c, m, sy + 70, room, 56, "ADD " .. name, true, add(Dice.of(state.size)), { UI.UI })
  end
  c:text(m, sy + 140, room, 28, full and "The tray is full: twelve dice at most." or "Tap a die to add it to the tray.",
    UI.BUTTON, { regular = true })
  UI.bottomBar(c, "CLEAR", clear, "DONE", Nav.pop, true)
end

-- ---- the log ---------------------------------------------------------------------

-- Every roll kept, newest first, a page at a time.
function Log:page(dir)
  self.at = self.at + dir
  Nav.refresh()
end

function Log:draw(c)
  local log, m, width = state.log, UI.MARGIN, c.W - 2 * UI.MARGIN
  local top = UI.HEADER_H + 16
  local aPage = (c.H - UI.BAR_H - 20 - top) // ROLL_H
  local pages = math.ceil(#log / aPage)
  self.at = pages > 0 and self.at % pages or 0
  UI.header(c, "DICE LOG", pages > 1 and (self.at + 1) .. "/" .. pages or #log > 0 and tostring(#log) or nil)
  if #log == 0 then c:text(m, 300, width, 40, "Nothing rolled yet.", UI.UI) end
  for i = 0, aPage - 1 do
    local r = log[#log - self.at * aPage - i]
    if not r then break end
    row(c, r, m, top + i * ROLL_H, width, state.total)
    c:black(m, top + i * ROLL_H + 60, width, 1)
  end
  local clearKey = #log > 0 and function()
    UI.ask("Clear the dice log?", "CLEAR", function()
      state.log = {}
      self.at = 0
      changed()
    end)
  end or function() end
  -- The main key turns the page; from the last it goes back to the first.
  if pages > 1 then
    UI.bottomBar(c, "CLEAR", clearKey, self.at + 1 < pages and "NEXT" or "FIRST", function() self:page(1) end, true)
  else
    UI.bottomBar(c, "CLEAR", clearKey, "DONE", Nav.pop, true)
  end
end

return Screen
