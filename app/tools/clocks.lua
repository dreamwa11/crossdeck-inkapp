-- Clocks and tracks: a band each, the picture on the left (a clock) or across (a
-- track's boxes), its name and state, and its moves. EDIT swaps the moves for its
-- name, its size or rank and X to remove it, and puts keys over a track to correct it
-- by a box and to set its length. After the KOReader plugin's clocksscreen.lua and
-- CrossDeck's TabletopScreens.cpp.

local Clocks = require("core.clocks")
local Nav = require("nav")
local Store = require("store")
local UI = require("ui")
local rng = require("rng").roll

local Screen = {}
Screen.__index = Screen

local function load() return Clocks.fromSave(Store.read("clocks")) end

-- The one nearest its end, for the menu: "ALARM 3/6".
local function status(list)
  local best, least
  for _, k in ipairs(list) do
    local left = Clocks.room(k) - k.filled
    if k.kind == "track" then left = left / Clocks.RANK_TICKS[k.size + 1] end
    if not least or left < least then best, least = k, left end
  end
  if not best then return "None yet" end
  if best.kind == "clock" then return Clocks.name(best) .. " " .. best.filled .. "/" .. best.size end
  return Clocks.name(best) .. " " .. best.filled // 4 .. "/" .. Clocks.length(best)
end

function Screen.new() return setmetatable({ list = load(), editing = false }, Screen) end

function Screen:changed()
  Store.write("clocks", self.list)
  Store.setStatus("clocks", status(self.list))
  Nav.refresh()
end

local BAND, GAP, ROW = 150, 10, 46 -- a band, between two, and a row of its keys

function Screen:clock(c, t, y, on)
  local x, w, r = UI.MARGIN, c.W - 2 * UI.MARGIN, 61
  local left = x + 14 + 2 * r + 16
  local rw = x + w - 14 - left
  c:text(left, y + 6, rw, 32, Clocks.name(t), UI.UI, { align = "left" })
  c:text(left, y + 40, rw, 28, Clocks.status(t), UI.BUTTON, { align = "left", regular = not Clocks.isFull(t) })
  c:clockFace(x + 14 + r, y + BAND / 2, r, t.size, t.filled)
  -- The clock itself is a + SLICE.
  if not self.editing then
    c:hot(x, y, 2 * r + 28, BAND, on(Clocks.tick, 1), true)
    local ry = y + BAND - ROW - 10
    UI.key(c, left, ry, 64, ROW, "-", false, on(Clocks.tick, -1), { UI.UI })
    if Clocks.isFull(t) then
      UI.keyOff(c, left + 72, ry, rw - 72, ROW, "FULL")
    else
      UI.key(c, left + 72, ry, rw - 72, ROW, "+ SLICE", true, on(Clocks.tick, 1))
    end
  end
  return left, rw
end

function Screen:track(c, t, y, on)
  local x, w = UI.MARGIN, c.W - 2 * UI.MARGIN
  local left, rw = x + 14, w - 28
  local ry = y + BAND - ROW - 10
  if self.editing then
    -- By a box, whatever the rank, and its length.
    local bw, sw, ay = 78, 46, y + 8
    UI.key(c, left, ay, bw, ROW - 4, "- BOX", false, on(Clocks.adjust, -4))
    UI.key(c, left + bw + 8, ay, bw, ROW - 4, "+ BOX", false, on(Clocks.adjust, 4))
    local less, more = left + 2 * (bw + 8), left + rw - sw
    if Clocks.canStretch(t) then
      UI.key(c, less, ay, sw, ROW - 4, "-", false, on(Clocks.stretch, -1), { UI.UI })
      UI.key(c, more, ay, sw, ROW - 4, "+", false, on(Clocks.stretch, 1), { UI.UI })
    else
      UI.keyOff(c, less, ay, sw, ROW - 4, "-", { UI.UI })
      UI.keyOff(c, more, ay, sw, ROW - 4, "+", { UI.UI })
    end
    c:text(less + sw + 4, ay, more - less - sw - 8, ROW - 4, "LENGTH " .. Clocks.length(t), UI.BUTTON)
    c:trackBoxes(left, y + 58, rw, 26, t.filled, Clocks.length(t))
    return left, rw
  end
  local name, said = Clocks.name(t), Clocks.status(t)
  c:text(left, y + 4, rw, 30, name, UI.UI, { align = "left" })
  c:text(left + rw / 2 - 20, y + 4, rw / 2 + 20, 30, said, UI.BUTTON, { align = "right", regular = not t.result })
  local note = Clocks.note(t)
  -- A shorter track with a rank says where its ROLL went.
  local why = not Clocks.isPlain(t) and not Clocks.hasRoll(t) and "no ROLL under 10" or nil
  local ww = why and c:textWidth(why, UI.TILE, true) + 10 or 0
  if why and c:textWidth(note, UI.TILE, true) > rw - ww then note = note:gsub(" A MARK$", "") end
  c:text(left, y + 32, rw - ww, 22, note, UI.TILE, { align = t.result and "right" or "left", regular = true })
  if why then c:text(left + rw - ww, y + 32, ww, 22, why, UI.TILE, { align = "right", regular = true }) end
  c:trackBoxes(left, y + 58, rw, 26, t.filled, Clocks.length(t))

  local kw = 88
  UI.key(c, left, ry, kw, ROW, "- TICK", false, on(Clocks.adjust, -1))
  UI.key(c, left + kw + 8, ry, kw, ROW, "+ TICK", false, on(Clocks.adjust, 1))
  local mark, roll = left + 2 * (kw + 8), left + rw - kw
  UI.key(c, mark, ry, (Clocks.hasRoll(t) and roll - 8 or left + rw) - mark, ROW,
    "MARK +" .. Clocks.step(t.size), true, on(Clocks.tick, 1))
  if Clocks.canRoll(t) then
    UI.key(c, roll, ry, kw, ROW, "ROLL", false, function()
      Clocks.progressRoll(t, rng)
      self:changed()
    end)
  elseif Clocks.hasRoll(t) then
    UI.keyOff(c, roll, ry, kw, ROW, "ROLL")
  end
end

-- Name, size and remove. A track's rank gets the wider key.
function Screen:edit(c, i, t, y, left, rw)
  local ry, xw = y + BAND - ROW - 10, 46
  local nw = (rw - xw - 16) // 2 - (t.kind == "clock" and 0 or 8)
  UI.key(c, left, ry, nw, ROW, Clocks.name(t), false, function()
    Clocks.cycleName(t)
    self:changed()
  end)
  UI.key(c, left + nw + 8, ry, rw - xw - 16 - nw, ROW, Clocks.sizeLabel(t), false, function()
    Clocks.cycleSize(t)
    self:changed()
  end)
  UI.key(c, left + rw - xw, ry, xw, ROW, "X", true, function()
    -- By the tracker itself: a second tap before the redraw must not take the next one.
    if self.list[i] ~= t then return end
    Clocks.remove(self.list, i)
    if #self.list == 0 then self.editing = false end
    self:changed()
  end)
end

function Screen:draw(c)
  local list, m, W = self.list, UI.MARGIN, c.W
  local top = UI.HEADER_H + 14
  UI.header(c, "CLOCKS", #list > 0 and #list .. " of " .. Clocks.MAX or nil)
  for i, t in ipairs(list) do
    local y = top + (i - 1) * (BAND + GAP)
    c:stroke(m, y, W - 2 * m, BAND, 2, 12)
    local function on(fn, by)
      return function() if fn(t, by) then self:changed() end end
    end
    local left, rw = self[t.kind](self, c, t, y, on)
    if self.editing then self:edit(c, i, t, y, left, rw) end
  end
  if #list < Clocks.MAX then
    local y, kw = top + #list * (BAND + GAP), (W - 2 * m - 16) // 3
    for i, a in ipairs({
      { "+ CLOCK", "4, 6 or 8 slices", "clock" },
      { "+ TRACK", "1 box a mark", "track", Clocks.PLAIN },
      { "+ VOW", "Ironsworn ranks", "track", Clocks.DANGEROUS },
    }) do
      local x = m + (i - 1) * (kw + 8)
      UI.key(c, x, y, kw, 52, a[1], false, function()
        Clocks.add(list, a[3], a[4])
        self:changed()
      end, { UI.UI })
      c:text(x, y + 56, kw, 22, a[2], UI.TILE, { regular = true })
    end
  end
  if #list == 0 then
    c:para(m, top + 110, W - 2 * m, 200,
      "A clock fills slice by slice until its event happens. A track fills box by box as you go. "
      .. "A vow is Ironsworn's progress track: its rank says what a MARK adds, and you ROLL "
      .. "when you try to finish.", UI.BUTTON, { regular = true })
  end
  UI.bottomBar(c, self.editing and "DONE" or "EDIT", function()
    self.editing = not self.editing and #list > 0
    Nav.refresh()
  end, "CLOSE", Nav.pop, true)
end

return Screen
