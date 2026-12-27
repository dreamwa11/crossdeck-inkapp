-- The list of oracles: which one to use, and which show at all.

local Files = require("files")
local MyTables = require("core.mytables")
local Nav = require("nav")
local UI = require("ui")

local List = {}
List.__index = List

local NAMES = {
  { "Fantasy", "Ironsworn and Delve" }, { "Sci-Fi", "Starforged" }, { "Mystery", "Small-town mystery" },
  { "One Page Solo Engine", "A whole GM on one page" }, { "Recluse", "White die against black die" },
  { "Mythic GME 2e", "Fate Chart, chaos, scenes, events" }, { "My tables" },
}

function List.new(oracle)
  oracle:tables() -- for how many there are
  return setmetatable({ s = oracle }, List)
end

local function many(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

function List:draw(c)
  local s, o = self.s, self.s.options
  local m, w = UI.MARGIN, c.W - 2 * UI.MARGIN
  UI.header(c, "ORACLES")
  local top, h, step, keyW = 82, 66, 73, 76
  local now, ring = s:current(), nil
  for i, name in ipairs(NAMES) do
    local y, nw = top + (i - 1) * step, w - keyW - 8
    local on = MyTables.shows(o, i)
    c:stroke(m, y, nw, h, i == now and 4 or 2, 10)
    c:text(m + 16, y + 5, nw - 32, 32, name[1], UI.UI, { align = "left" })
    c:text(m + 16, y + 36, nw - 32, 24, name[2] or many(#s.library.table, "table") .. " in "
      .. many(#s.library.file, "file"), UI.TILE, { align = "left", regular = true })
    c:hot(m, y, nw, h, function()
      -- One that was off comes back on.
      if not on then MyTables.toggle(o, i) end
      s:use(i)
      s:save()
      Nav.pop()
    end)
    if i == now then ring = { x = m, y = y } end
    UI.key(c, m + nw + 8, y, keyW, h, on and "ON" or "OFF", on, function()
      if not MyTables.toggle(o, i) then return end -- the last one showing stays
      local at = s:current()
      if not MyTables.shows(o, at) then s:use(MyTables.visible(o, at)) end
      s:save()
      Nav.refresh()
    end)
  end
  c:para(m, top + #NAMES * step + 4, w, 124, "Tap a name to use it. OFF takes it out of the oracle; its log stays. "
    .. "My tables are .txt files in " .. Files.folder() .. " on the card, their names starting with \"tables\".",
    UI.TILE, { align = "left", regular = true })
  UI.bottomBar(c, "LOG", function()
    Nav.pop()
    s:openLog()
  end, "DONE", Nav.pop, true)
  c.defaultFocus = ring
end

return List
