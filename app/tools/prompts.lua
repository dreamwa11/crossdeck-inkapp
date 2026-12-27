-- Prompts. The list: each deck with where you are in it, the one read last marked. A deck:
-- its section and place, the prompt on a card, then back one, next, shuffle or in order, and
-- start over; a tap on the card or a page button goes on. After the KOReader plugin's
-- promptsscreen.lua.

local Files = require("files")
local Nav = require("nav")
local Prompts = require("core.prompts")
local Rng = require("rng")
local Store = require("store")
local UI = require("ui")

local Screen, Deck = {}, {}
Screen.__index, Deck.__index = Screen, Deck

local p -- the saved places, shared by the two screens

local function save()
  Store.write("prompts", p)
  local at = p.places[p.last]
  Store.setStatus("prompts", p.last == "" and "Your .txt decks"
    or Files.shown(p.last) .. (at and at.pos >= 0 and ", " .. at.pos + 1 or ""))
end

local function open(name)
  local text = Files.read(name, Prompts.FILE_BYTES)
  if not text then return end
  local deck = Prompts.parse(text)
  p.last = name
  local at = Prompts.placeFor(p, name)
  at.pos = math.min(at.pos, #deck.prompts) -- the file may have got shorter
  save()
  Nav.push(setmetatable({ name = name, deck = deck, at = at, order = Prompts.dealOrder(at, #deck.prompts) }, Deck))
end

function Screen.new()
  p = Store.read("prompts")
  if not Prompts.valid(p) then p = Prompts.new() end
  return setmetatable({ sheet = 0, files = Files.list("prompt", Prompts.EXAMPLE_NAME, Prompts.EXAMPLE) }, Screen)
end

-- The deck read last opens first; Back goes to the list.
function Screen:opened()
  for _, f in ipairs(self.files) do
    if f == p.last then return open(f) end
  end
end

local ROWS, ROW = 6, 82

function Screen:page(dir)
  self.sheet = self.sheet + dir
  Nav.refresh()
end

function Screen:draw(c)
  local m, w = UI.MARGIN, c.W - 2 * UI.MARGIN
  local pages = math.max(1, math.ceil(#self.files / ROWS))
  self.sheet = self.sheet % pages
  UI.header(c, "PROMPTS", pages > 1 and self.sheet + 1 .. "/" .. pages or nil)
  if #self.files == 0 then
    c:para(m, 180, w, 200, "No decks yet.", UI.UI)
  end
  for i = 1, ROWS do
    local f = self.files[self.sheet * ROWS + i]
    if not f then break end
    local y, at = 82 + (i - 1) * ROW, p.places[f]
    UI.card(c, m, y, w, ROW - 10)
    if f == p.last then c:black(m + 9, y + 14, 5, ROW - 38) end
    c:text(m + 24, y + 9, w - 44, 30, Files.shown(f), UI.UI, { align = "left" })
    c:text(m + 24, y + 38, w - 44, 24, (at and at.pos >= 0 and "Prompt " .. at.pos + 1 or "Not started")
      .. (at and at.shuffled and ", shuffled" or ""), UI.BUTTON, { align = "left", regular = true })
    c:hot(m, y, w, ROW - 10, function() open(f) end)
  end
  c:para(m, 590, w, 130, "Decks are .txt files in " .. Files.folder() .. " on the card, their names starting with "
    .. "\"prompts\": one prompt a line, ## before a section's name, # before a note.", UI.TILE,
    { align = "left", regular = true })
  if pages > 1 then UI.bottomBar(c, nil, nil, "NEXT", function() self:page(1) end, "plain") else UI.bottomBar(c) end
end

-- ---- a deck ----------------------------------------------------------------------

function Deck:changed()
  save()
  Nav.refresh()
end

-- Past the last prompt is the end of the deck; before the first is the cover.
function Deck:page(dir)
  local to = math.max(-1, math.min(#self.deck.prompts, self.at.pos + dir))
  if to == self.at.pos then return end
  self.at.pos = to
  self:changed()
end

function Deck:restart(turn)
  local at = self.at
  if turn then at.shuffled = not at.shuffled end
  if at.shuffled then at.seed = Rng.seed() end
  at.pos = -1
  self.order = Prompts.dealOrder(at, #self.deck.prompts)
  self:changed()
end

function Deck:draw(c)
  local m, w = UI.MARGIN, c.W - 2 * UI.MARGIN
  local deck, at = self.deck, self.at
  local count, dealt = #deck.prompts, at.pos >= 0 and at.pos < #deck.prompts
  UI.header(c, Files.shown(self.name))
  local where = dealt and at.pos + 1 .. " / " .. count or count == 1 and "1 prompt" or count .. " prompts"
  local ww = c:textWidth(where, UI.BUTTON, true)
  c:text(m + w - ww, 80, ww, 24, where, UI.BUTTON, { regular = true })
  local n = dealt and self.order[at.pos + 1] or nil
  local label = n and deck.section[n] > 0 and deck.sections[deck.section[n]] or at.shuffled and "SHUFFLED" or ""
  c:text(m, 80, w - ww - 16, 24, UI.clean(label), UI.BUTTON, { align = "left" })

  local y, h = 112, 536
  UI.card(c, m, y, w, h)
  c:hot(m, y, w, h, function() self:page(1) end, true)
  local x, iw, room = m + 30, w - 60, h - 60
  if n or count == 0 then
    -- As large as shows it all.
    local text = n and UI.clean(deck.prompts[n]) or "This deck has no prompts yet. Each line of its file is one."
    local size, plain = UI.BUTTON, { regular = true }
    for _, z in ipairs({ UI.DISPLAY, UI.UI }) do
      if c:height(text, iw, z, plain) <= room then
        size = z
        break
      end
    end
    local th = math.min(room, c:height(text, iw, size, plain))
    c:para(x, y + (h - th) / 2, iw, room, text, size, plain)
  else
    -- The cover, or the end.
    local over = at.pos >= count
    c:para(x, y + 170, iw, 70, over and "The end" or Files.shown(self.name), UI.DISPLAY)
    c:para(x, y + 260, iw, 90, over and "Every prompt has been dealt. Start over to deal again."
      or "Tap the card for the first prompt.", UI.UI, { regular = true })
  end
  UI.row(c, m, 662, w, 56, 10, {
    { label = at.shuffled and "IN ORDER" or "SHUFFLE", fn = function() self:restart(true) end },
    { label = "START OVER", fn = function() self:restart() end },
  })
  UI.bottomBar(c, "BACK ONE", function() self:page(-1) end, "NEXT", function() self:page(1) end, at.pos < count)
end

return Screen
