-- Tarot: one card, or three for past, present and future, from all 78 or only the
-- major or minor arcana, with reversals on or off; the earlier draws in a strip. After
-- the KOReader plugin's cardsscreen.lua.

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
  local s = Store.read("tarot")
  if type(s) ~= "table" or not Cards.validDeck(s.deck, Cards.TAROT)
    or not (s.arcana == 0 or s.arcana == 1 or s.arcana == 2) then
    s = { reversals = true, spread = false, arcana = 0, deck = Cards.newDeck() }
    Cards.shuffle(s.deck, true, s, rng)
  end
  return setmetatable({ s = s }, Screen)
end

function Screen:changed()
  Store.write("tarot", self.s)
  Store.setStatus("tarot", #self.s.deck.order .. " of " .. self.s.deck.size .. " left")
  Nav.refresh()
end

function Screen:shuffle()
  Cards.shuffle(self.s.deck, true, self.s, rng)
  self:changed()
end

function Screen:drawCards()
  local s = self.s
  if Cards.draw(s.deck, s.spread and Cards.SPREAD or 1, true, s.reversals, rng) > 0 then
    self:changed()
    -- A whole new picture: a full refresh clears the ghost of the last.
    Nav.refresh(true)
  end
end

function Screen:page(dir) if dir > 0 then self:drawCards() end end
function Screen:closed() Art.release() end

local PLACES = { "PAST", "PRESENT", "FUTURE" }

function Screen:draw(c)
  local s, m, W = self.s, UI.MARGIN, c.W
  local deck = s.deck
  UI.header(c, "TAROT", #deck.order .. " LEFT")
  UI.row(c, m, 84, W - 2 * m, 44, 8, {
    { label = "ONE", on = not s.spread, fn = function() s.spread = false self:changed() end },
    { label = "THREE", on = s.spread, fn = function() s.spread = true self:changed() end },
    -- Which arcana the deck holds: a tap goes through all, major and minor.
    { label = Cards.ARCANA[s.arcana + 1], on = s.arcana ~= 0, fn = function()
      s.arcana = (s.arcana + 1) % #Cards.ARCANA
      self:shuffle()
    end },
    { label = "REVERSED", on = s.reversals, fn = function() s.reversals = not s.reversals self:changed() end },
  })
  if #deck.current <= 1 then
    local w, h, y = 236, 360, 146
    local x = (W - w) // 2
    if #deck.current == 0 then
      CardArt.back(c, x, y, w, h, deck.back)
      c:text(m, y + h + 8, W - 2 * m, 30, #deck.order > 0 and "Shuffled. Tap DRAW." or "The deck is empty.",
        UI.BUTTON, { regular = true })
    else
      local d = deck.current[1]
      CardArt.tarot(c, x, y, w, h, d, "big")
      c:text(m, y + h + 8, W - 2 * m, 30, Cards.name(d.id, true) .. (d.reversed and ", REVERSED" or ""), UI.BUTTON)
    end
  else
    -- The place heads each card, its name under it, REVERSED last.
    local w, h, y = 140, 226, 194
    local gap = (W - 2 * m - 3 * w) // 2
    for i, card in ipairs(deck.current) do
      local x = m + (i - 1) * (w + gap)
      c:text(x, y - 34, w, 28, PLACES[i], UI.BUTTON, { regular = true })
      CardArt.tarot(c, x, y, w, h, card, "spread")
      c:para(x, y + h + 8, w, 48, Cards.name(card.id, true), UI.TILE)
      if card.reversed then c:text(x, y + h + 60, w, 24, "REVERSED", UI.TILE, { regular = true }) end
    end
  end
  CardArt.earlier(c, deck, true, 558)
  local left, want = #deck.order, s.spread and Cards.SPREAD or 1
  UI.bottomBar(c, "SHUFFLE", function() self:shuffle() end,
    left == 0 and "EMPTY" or s.spread and left >= want and "DRAW 3" or "DRAW", function() self:drawCards() end, left > 0)
end

return Screen
