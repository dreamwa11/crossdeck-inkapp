-- Hit points: one counter, two or three, each a band with -1 and -5 on the left and +1
-- and +5 on the right, its name (tap to rename) and its starting value (tap for the next
-- usual one). One counter shows its last changes. After the KOReader plugin's hpscreen.lua.

local HP = require("core.hitpoints")
local Nav = require("nav")
local Store = require("store")
local UI = require("ui")

local Screen = {}
Screen.__index = Screen

function Screen.new()
  local h = Store.read("hp")
  return setmetatable({ h = HP.valid(h) and h or HP.new() }, Screen)
end

function Screen:changed()
  local h, parts = self.h, {}
  Store.write("hp", h)
  -- Each by the first word of its name: "YOU 17, Ogre 9".
  for i = 1, h.shown do parts[i] = (HP.nameOf(h, i):match("^%S+") or HP.NAMES[i]) .. " " .. h.value[i] end
  Store.setStatus("hp", table.concat(parts, ", "))
  Nav.refresh()
end

function Screen:rename(i)
  UI.askText("Name this counter", self.h.name[i], function(name)
    HP.rename(self.h, i, name)
    self:changed()
  end)
end

local NEXT = { "TWO", "THREE", "ONE" }

function Screen:draw(c)
  local h, m, W, n = self.h, UI.MARGIN, c.W, self.h.shown
  UI.header(c, "HIT POINTS")
  local barY, top = c.H - UI.BAR_H - 12, 82
  local gap = n > 2 and 10 or 16
  local ph = ((n > 1 and barY - 14 or barY - 120) - top - (n - 1) * gap) // n
  local side, five, pad = 112, n > 2 and 50 or 64, n > 2 and 8 or 10
  for i = 1, n do
    local y = top + (i - 1) * (ph + gap)
    c:stroke(m, y, W - 2 * m, ph, 2, 12)
    local mh = ph - 3 * pad - five
    local minus, plus, fy = m + 10, W - m - 10 - side, y + 2 * pad + mh
    local function key(x, ky, kh, by, size)
      -- What takes away has the thick edge.
      c:stroke(x, ky, side, kh, by < 0 and 4 or 2, 12)
      c:text(x + 4, ky, side - 8, kh, (by > 0 and "+" or "") .. by, size)
      c:hot(x, ky, side, kh, function()
        HP.add(h, i, by)
        self:changed()
      end)
    end
    key(minus, y + pad, mh, -1, UI.LARGE)
    key(plus, y + pad, mh, 1, UI.LARGE)
    key(minus, fy, five, -5, UI.DISPLAY)
    key(plus, fy, five, 5, UI.DISPLAY)
    -- Its name; with several, each its own reset beside it.
    local mx = minus + side + 8
    local mw = plus - 8 - mx
    local nw = n > 1 and mw - 84 or mw
    local name = HP.nameOf(h, i)
    c:text(mx, y + pad, nw - 4, 38, name, c:fit(name, nw - 4, { UI.UI, UI.BUTTON }), { align = n > 1 and "left" or nil })
    c:hot(mx, y + pad, nw - 2, 38, function() self:rename(i) end)
    if n > 1 then
      UI.key(c, mx + mw - 80, y + pad, 80, 38, "RESET", false, function()
        HP.resetOne(h, i)
        self:changed()
      end)
    end
    local v = tostring(h.value[i])
    c:text(mx, y + pad + 40, mw, mh - 40, v, c:fit(v, mw, n > 2 and { UI.LARGE, UI.DISPLAY } or { UI.HUGE, UI.LARGE, UI.DISPLAY }))
    UI.key(c, mx, fy + (five - 44) // 2, mw, 44, "START " .. h.start[i], false, function()
      HP.nextStart(h, i)
      self:changed()
    end)
  end
  if n == 1 then
    UI.label(c, barY - 102, "CHANGES")
    local line = HP.changesLine(h)
    c:text(m, barY - 72, W - 2 * m, 44, line, c:fit(line, W - 2 * m, { UI.UI, UI.BUTTON }), { regular = #h.change == 0 })
  end
  UI.bottomBar(c, NEXT[n], function()
    h.shown = h.shown % HP.COUNTERS + 1
    self:changed()
  end, "RESET", function()
    HP.reset(h)
    self:changed()
  end, true)
end

return Screen
