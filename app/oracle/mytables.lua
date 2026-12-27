-- The oracle on My tables: the last roll in a card, then every table by its file, a tap
-- away; and what needs a look in the files. After the KOReader plugin's mytablesscreen.lua.

local Files = require("files")
local Memory = require("memory")
local MyTables = require("core.mytables")
local Nav = require("nav")
local UI = require("ui")

local Mine = {}

local LEFT, PLAIN = { align = "left" }, { align = "left", regular = true }

-- A result line takes about 160 bytes besides its words once read. This much of the
-- reader's memory is for the tables; files past it are left out, and the screen says so.
local ROOM, A_LINE = 160000, 160

function MyTables.rest()
  pcall(function() ctx.budget:extend() end)
  Memory.tidy()
end

--- Every table in the user's files, and the names of the files there was no room for.
function Mine.read()
  local lib, used, skipped = MyTables.newLibrary(), 0, {}
  for i, name in ipairs(Files.list("table", MyTables.EXAMPLE_NAME, MyTables.EXAMPLE)) do
    -- One more than fit, so the library can say that there are too many.
    if i > MyTables.MAX_FILES + 1 then break end
    MyTables.rest()
    local text = Files.read(name, MyTables.FILE_BYTES + 1)
    local cost = 0
    if text then
      local _, lines = text:gsub("[\r\n]", "")
      cost = #text + (lines + 1) * A_LINE
    end
    if used + cost > ROOM then
      skipped[#skipped + 1] = Files.shown(name)
    else
      used = used + cost
      MyTables.scan(lib, Files.shown(name) .. ".txt", text)
    end
  end
  return lib, skipped
end

-- The last roll: its table, the first sentence as large as leaves room for the rest, the
-- rest, and the dice.
local PAIRS = { { UI.DISPLAY, UI.UI }, { UI.DISPLAY, UI.BUTTON }, { UI.UI, UI.UI }, { UI.UI, UI.BUTTON }, { UI.BUTTON, UI.BUTTON } }

local function rollCard(c, x, y, w, h, last, any)
  c:stroke(x, y, w, h, 2, 14)
  local ix, iw = x + 16, w - 32
  if not last then
    local s = any and "Tap a table to roll on it." or "No tables yet."
    c:text(ix, y, iw, h, s, UI.UI)
    return
  end
  local t, b = MyTables.title(last), MyTables.body(last)
  c:text(ix, y + 10, iw, 22, last.table, UI.TILE, PLAIN)
  local top, room = y + 38, h - 76
  for i, pair in ipairs(PAIRS) do
    local th = c:height(t, iw, pair[1])
    local need = th + (b ~= "" and c:height(b, iw, pair[2], PLAIN) or 0)
    if need <= room and (pair[1] ~= UI.DISPLAY or th < 40) or i == #PAIRS then
      th = c:para(ix, top, iw, room, t, pair[1], LEFT)
      if b ~= "" and room - th >= 20 then c:para(ix, top + th, iw, room - th, b, pair[2], PLAIN) end
      break
    end
  end
  c:text(ix, y + h - 32, iw, 22, MyTables.meta(last), UI.TILE, PLAIN)
end

local ROW, STEP, FILE_ROW = 44, 51, 28

-- The tables by file, a heading over each file's and again at the top of a page. Returns
-- the pages, each a list of { kind, index, y }, and the page with table `last` on it.
local function lay(lib, top, bottom, last)
  local pages, page, lastPage, y, file = {}, {}, 1, top, nil
  local function put(kind, index, h)
    page[#page + 1] = { kind = kind, index = index, y = y }
    y = y + h
  end
  if lib.problems > 0 then put("look", 0, STEP) end
  for i, t in ipairs(lib.table) do
    if y + (t.file ~= file and FILE_ROW or 0) + ROW > bottom then
      pages[#pages + 1] = page
      page, y, file = {}, top, nil
    end
    if t.file ~= file then
      file = t.file
      put("file", file, FILE_ROW)
    end
    if i == last then lastPage = #pages + 1 end
    put("table", i, STEP)
  end
  pages[#pages + 1] = page
  return pages, lastPage
end

--- Draws the oracle on My tables; `s` is the Oracle's screen.
function Mine.draw(s, c)
  local lib, o = s.library, s.options
  local m, w = UI.MARGIN, c.W - 2 * UI.MARGIN
  local last = MyTables.find(lib, o.file, o.table)
  local barY = c.H - UI.BAR_H - 12
  UI.header(c, "ORACLE", nil, { "MY TABLES", function() s:openOracles() end })
  rollCard(c, m, 78, w, 176, s.rolls[#s.rolls], #lib.table > 0)
  local top, bottom = 264, barY - 6
  if #s.skipped > 0 then
    c:text(m, bottom - 24, w, 24, #s.skipped .. (#s.skipped == 1 and " file" or " files") .. " left out, too long: "
      .. table.concat(s.skipped, ", "), UI.TILE, PLAIN)
    bottom = bottom - 28
  end
  -- The whole height when one page holds them, else room for the pager.
  local pages, lastPage = lay(lib, top, bottom, last)
  s.pages, s.shownPage = 1, 1
  if #pages > 1 then
    local y = bottom - 44
    pages, lastPage = lay(lib, top, y - 4, last)
    s.pages, s.shownPage = #pages, math.max(1, math.min(s.tablePage or lastPage, #pages))
    UI.key(c, m, y, 64, 42, "<", false, function() s:page(-1) end)
    c:text(m + 72, y, w - 144, 42, "PAGE " .. s.shownPage .. " OF " .. #pages, UI.BUTTON)
    UI.key(c, m + w - 64, y, 64, 42, ">", false, function() s:page(1) end)
  end
  local first
  for _, item in ipairs(pages[s.shownPage]) do
    if item.kind == "file" then
      UI.label(c, item.y + 2, MyTables.shownFile(lib.file[item.index]))
    else
      local t = item.kind == "table" and lib.table[item.index]
      local left = t and t.name or lib.problems == 1 and "1 thing to check in your files"
        or lib.problems .. " things to check in your files"
      local right = t and MyTables.dieName(t) or ">"
      local rw = c:textWidth(right, UI.BUTTON) + 2
      c:stroke(m, item.y, w, ROW, t and item.index == last and 4 or 2, 10)
      c:text(m + 14, item.y, w - 40 - rw, ROW, left, UI.BUTTON, LEFT)
      c:text(m + w - 14 - rw, item.y, rw, ROW, right, UI.BUTTON)
      c:hot(m, item.y, w, ROW, function()
        if t then s:rollOn(item.index) else Nav.push(Mine.check(lib)) end
      end)
      first = first or t and { x = m, y = item.y }
    end
  end
  UI.bottomBar(c, "LOG", function() s:openLog() end, "AGAIN", function() s:again() end, last ~= nil)
  if not last then c.defaultFocus = first end
end

-- ---- what needs a look in the files ----------------------------------------------

local Check = {}
Check.__index = Check

function Mine.check(lib) return setmetatable({ lib = lib, at = 0 }, Check) end

function Check:page(dir)
  self.at = self.at + dir
  Nav.refresh()
end

function Check:draw(c)
  local lib, m, w = self.lib, UI.MARGIN, c.W - 2 * UI.MARGIN
  local top, foot = 84, c.H - UI.BAR_H - 12 - 34
  self.starts = self.starts or UI.paginate(#lib.problem, foot - 8 - top,
    function(i) return 28 + c:height(MyTables.explain(lib.problem[i]), w, UI.TILE, PLAIN) + 16 end)
  local pages = #self.starts
  self.at = self.at % math.max(1, pages)
  UI.header(c, "CHECK FILES", pages > 1 and self.at + 1 .. "/" .. pages or tostring(lib.problems))
  local y = top
  for i = self.starts[self.at + 1] or 1, (self.starts[self.at + 2] or #lib.problem + 1) - 1 do
    c:text(m, y, w, 26, MyTables.where(lib, lib.problem[i]), UI.BUTTON, LEFT)
    y = y + 28 + c:para(m, y + 28, w, nil, MyTables.explain(lib.problem[i]), UI.TILE, PLAIN) + 16
    c:black(m, y - 9, w, 1)
  end
  c:text(m, foot, w, 24, lib.problems > #lib.problem and "And " .. lib.problems - #lib.problem
    .. " more. Everything else still rolls." or "Everything else in these files still rolls.", UI.TILE, { regular = true })
  if pages > 1 then
    UI.bottomBar(c, "LIST", Nav.pop, self.at + 1 < pages and "NEXT" or "FIRST", function() self:page(1) end, true)
  else
    UI.bottomBar(c, nil, nil, "DONE", Nav.pop, true)
  end
end

return Mine
