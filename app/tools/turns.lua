-- Turns: a card says whose turn it is and who comes next, over the list, highest
-- initiative first. Tapping someone opens a screen of their own. After the KOReader plugin's
-- turnsscreen.lua.

local Nav = require("nav")
local Store = require("store")
local Turns = require("core.turns")
local UI = require("ui")
local rng = require("rng").roll

local Screen, Person = {}, {}
Screen.__index, Person.__index = Screen, Person

local t -- the saved list, shared by the two screens

function Screen.new()
  t = Store.read("turns")
  if not Turns.valid(t) then t = Turns.new() end
  return setmetatable({}, Screen)
end

local function changed()
  Store.write("turns", t)
  Store.setStatus("turns", #t.e == 0 and "No one yet" or t.current == 0 and #t.e .. " ready"
    or "R" .. t.round .. ": " .. t.e[t.current].name)
  Nav.refresh()
end

local function person(e) return setmetatable({ e = e }, Person) end

-- New people start at 10; the order is set with - and + or a roll.
local function add()
  if #t.e >= Turns.MAX then return end
  local nobody = "Person " .. (#t.e + 1)
  local function put(name)
    local at = Turns.add(t, name:match("%S") and name or nobody, 10)
    changed()
    if at then Nav.push(person(t.e[at])) end
  end
  if not UI.askText("Who is it?", "", put) then put("") end
end

local function pass(dir)
  if #t.e == 0 then return end
  if dir > 0 then Turns.next(t) else Turns.previous(t) end
  changed()
end

function Screen:page(dir) pass(dir) end

local STEPS = {
  "Add everyone in the fight.",
  "Give each an initiative, or roll a d20. The highest goes first.",
  "Press START. NEXT TURN moves to the next one.",
}

local function empty(c)
  local m, y = UI.MARGIN, 110
  for i, step in ipairs(STEPS) do
    c.g:circle(m + 24, y + 24, 24, { line_width = 3 })
    c:text(m, y, 48, 48, tostring(i), UI.UI)
    local w = c.W - 2 * m - 66
    c:para(m + 66, y + (48 - c:height(step, w, UI.UI, { regular = true })) / 2, w, nil, step, UI.UI,
      { align = "left", regular = true })
    y = y + 108
  end
  UI.bottomBar(c, nil, nil, "+ ADD", add, true)
end

function Screen:draw(c)
  local m, W = UI.MARGIN, c.W
  local w, started = W - 2 * m, t.current > 0
  UI.header(c, "TURNS", started and "ROUND " .. t.round or nil)
  if #t.e == 0 then return empty(c) end

  -- Whose turn it is and who comes after, or who will start.
  local up, newRound = Turns.upNext(t)
  local big = started and t.e[t.current].name or #t.e == 1 and "1 person" or #t.e .. " people"
  local after = "Everyone is out"
  if up then
    after = started and "Then " .. t.e[up].name .. (newRound and ", round " .. t.round + 1 or "")
      or t.e[up].name .. " goes first"
  end
  local y = 80
  c:stroke(m, y, w, 116, 2, 12)
  c:text(m + 16, y + 8, w - 32, 22, started and "NOW" or "READY", UI.TILE, { align = "left", regular = true })
  c:text(m + 16, y + 30, w - 32, 44, big, UI.DISPLAY, { align = "left" })
  c:text(m + 16, y + 78, w - 32, 28, after, UI.BUTTON, { align = "left", regular = true })
  y = y + 126
  c:text(m, y, w / 2 - 40, 22, "INITIATIVE", UI.TILE, { align = "left", regular = true })
  c:text(W / 2 - 60, y, W / 2 + 60 - m, 22, "tap a name to change it", UI.TILE, { align = "right", regular = true })
  y = y + 28

  local actTop = c.H - UI.BAR_H - 24 - 46
  local rowH = math.min(56, (actTop - 8 - y) // #t.e)
  for i, e in ipairs(t.e) do
    local ry, h, now = y + (i - 1) * rowH, rowH - (rowH > 48 and 7 or 4), i == t.current
    c:stroke(m, ry, w, h, now and 4 or 2, 8)
    c:text(m + 4, ry, 58, h, tostring(e.init), UI.UI)
    c:black(m + 64, ry + 7, 2, h - 14)
    local tag = e.out and "OUT" or now and "NOW" or nil
    local tw = tag and c:textWidth(tag, UI.TILE) + 16 or 0
    local nx, room = m + 78, w - 78 - 12 - tw
    c:text(nx, ry, room, h, e.name, UI.UI, { align = "left", regular = not now })
    if e.out then c:black(nx, ry + h // 2, math.min(c:textWidth(e.name, UI.UI, true), room), 2) end
    if tag then c:text(W - m - 8 - tw, ry, tw, h, tag, UI.TILE) end
    c:hot(m, ry, w, h, function() Nav.push(person(e)) end)
  end

  local acts = {}
  if #t.e < Turns.MAX then acts[1] = { label = "+ ADD", fn = add } end
  if started then
    acts[#acts + 1] = { label = "RESTART", fn = function()
      UI.ask("Back to round 1?", "RESTART", function() Turns.restart(t) changed() end)
    end }
  end
  acts[#acts + 1] = { label = "REMOVE ALL", fn = function()
    UI.ask("Remove everyone?", "REMOVE", function() Turns.clear(t) changed() end)
  end }
  UI.row(c, m, actTop, w, 46, 8, acts)
  if started then
    UI.bottomBar(c, "PREVIOUS", function() pass(-1) end, "NEXT TURN", function() pass(1) end, true)
  else
    UI.bottomBar(c, nil, nil, "START", function() pass(1) end, true)
  end
end

-- ---- one person ------------------------------------------------------------------

-- Where they are now: the list is sorted again whenever an initiative changes.
function Person:at()
  for i, e in ipairs(t.e) do
    if e == self.e then return i end
  end
end

function Person:set(init)
  local i = self:at()
  if not i then return end
  Turns.setInit(t, i, init)
  changed()
end

function Person:page(dir) self:set(self.e.init - dir) end

function Person:draw(c)
  local e, m, W = self.e, UI.MARGIN, c.W
  local w, y = W - 2 * m, 84
  UI.header(c, e.name)
  UI.label(c, y, "INITIATIVE")
  y = y + 34
  local function step(x, label, by)
    c:stroke(x, y, 104, 104, 2, 12)
    c:text(x, y, 104, 104, label, UI.LARGE)
    c:hot(x, y, 104, 104, function() self:set(e.init + by) end)
  end
  step(m, "-", -1)
  step(W - m - 104, "+", 1)
  c:text(m + 104, y, w - 208, 104, tostring(e.init), UI.HUGE)
  y = y + 122
  local function key(label, fn)
    UI.key(c, m, y, w, 56, label, false, fn, { UI.UI })
    y = y + 68
  end
  key("ROLL A d20", function() self:set(rng(20) + 1) end)
  y = y + 24
  key("RENAME", function()
    UI.askText("Who is it?", e.name, function(name)
      local i = self:at()
      -- Nothing typed keeps the name they have.
      if i and name:match("%S") then
        Turns.rename(t, i, name)
        changed()
      end
    end)
  end)
  key(e.out and "BACK IN THE FIGHT" or "OUT OF THE FIGHT", function()
    local i = self:at()
    if i then Turns.toggleOut(t, i) changed() end
  end)
  if not e.out then
    c:text(m, y - 8, w, 24, "Skipped until you bring them back in.", UI.TILE, { regular = true })
  end
  y = y + 30
  key("REMOVE FROM THE LIST", function()
    local i = self:at()
    if i then Turns.remove(t, i) changed() end
    Nav.pop()
  end)
  UI.bottomBar(c, nil, nil, "DONE", Nav.pop, true)
end

return Screen
