-- Cards: one big playing card, the earlier draws in a strip under it, then back,
-- shuffle and draw. After the KOReader plugin's cardsscreen.lua.

local Art = require("art")
local CardArt = require("cardart")
local Cards = require("core.cards")
local Nav = require("nav")
local Store = require("store")
local UI = require("ui")
local rng = require("rng").roll

local Screen = {}
Screen.__index = Screen

function Screen.new()
  local s = Store.read("cards")
  if type(s) ~= "table" or not Cards.validDeck(s.deck, Cards.PLAYING + Cards.JOKERS) then
    s = { jokers = false, deck = Cards.newDeck() }
    Cards.shuffle(s.deck, false, s, rng)
  end
  return setmetatable({ s = s }, Screen)
end

function Screen:changed()
  Store.write("cards", self.s)
  Store.setStatus("cards", #self.s.deck.order .. " of " .. self.s.deck.size .. " left")
  Nav.refresh()
end

function Screen:shuffle()
  Cards.shuffle(self.s.deck, false, self.s, rng)
  self:changed()
end

function Screen:drawCard()
  if Cards.draw(self.s.deck, 1, false, false, rng) > 0 then self:changed() end
end

function Screen:page(dir) if dir > 0 then self:drawCard() end end
function Screen:closed() Art.release() end

function Screen:draw(c)
  local s, m = self.s, UI.MARGIN
  local deck = s.deck
  UI.header(c, "CARDS", #deck.order .. " LEFT")
  c:text(m, 84, 200, 44, "DECK OF " .. deck.size, UI.BUTTON, { align = "left" })
  UI.key(c, c.W - m - 170, 84, 170, 44, s.jokers and "JOKERS ON" or "JOKERS OFF", s.jokers, function()
    -- The deck changes size, so it is gathered and shuffled.
    s.jokers = not s.jokers
    self:shuffle()
  end)
  local w, h, y = 236, 330, 156
  local x = (c.W - w) // 2
  if #deck.current > 0 then
    local id = deck.current[1].id
    CardArt.playing(c, x, y, w, h, id)
    c:text(m, y + h + 8, c.W - 2 * m, 30, Cards.name(id, false), UI.BUTTON)
  else
    CardArt.back(c, x, y, w, h, deck.back)
    c:text(m, y + h + 8, c.W - 2 * m, 30, #deck.order > 0 and "Shuffled. Tap DRAW." or "The deck is empty.",
      UI.BUTTON, { regular = true })
  end
  CardArt.earlier(c, deck, false, 562)
  UI.bottomBar(c, "SHUFFLE", function() self:shuffle() end, #deck.order > 0 and "DRAW" or "EMPTY",
    function() self:drawCard() end, #deck.order > 0)
end

return Screen
