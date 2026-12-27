-- How a card looks: a playing card's corners and big suit, a tarot card's drawing, a
-- back, and the small cards in the strip of earlier draws. After the KOReader plugin's
-- cardart.lua, at CrossDeck's own sizes.

local Art = require("art")
local Cards = require("core.cards")
local UI = require("ui")

local CardArt = {}

local SUIT = { "spades", "hearts", "diamonds", "clubs" }
local TAROT_SUIT = { "wands", "cups", "swords", "pentacles" }

-- A suit, or its name where there are no pictures.
local function suit(c, name, size, x, y)
  if not Art.draw(c, name .. "_" .. size, x, y, size, size) then
    c:text(x - 20, y, size + 40, size, name, UI.TILE, { regular = true })
  end
end

function CardArt.back(c, x, y, w, h, back)
  Art.draw(c, "back" .. back, x + 6, y + 6, w - 12, h - 12)
  c:stroke(x, y, w, h, 3, 12)
end

function CardArt.playing(c, x, y, w, h, id)
  c:stroke(x, y, w, h, 3, 12)
  if Cards.isJoker(id) then
    c:text(x, y + 14, w, 40, "JOKER", UI.UI)
    Art.draw(c, "joker_220", x + 8, y + 54, w - 16, h - 62)
    return
  end
  local rank, name = Cards.RANK_SHORT[Cards.playingRank(id)], SUIT[Cards.playingSuit(id) + 1]
  c:text(x + 10, y + 10, 60, 44, rank, UI.DISPLAY)
  suit(c, name, 40, x + 20, y + 58)
  c:text(x + w - 70, y + h - 54, 60, 44, rank, UI.DISPLAY)
  suit(c, name, 40, x + w - 60, y + h - 98)
  suit(c, name, 96, x + (w - 96) / 2, y + (h - 96) / 2)
end

--- Pamela Colman Smith's drawing, `size` "big" or "spread", turned when reversed.
function CardArt.tarot(c, x, y, w, h, card, size)
  if not Art.draw(c, string.format("%s_%02d", size, card.id), x + 6, y + 6, w - 12, h - 12, card.reversed) then
    local name, f = Cards.name(card.id, true), size == "big" and UI.DISPLAY or UI.BUTTON
    local th = c:height(name, w - 24, f)
    c:para(x + 12, y + (h - th) / 2, w - 24, nil, name, f)
  end
  c:stroke(x, y, w, h, 3, 12)
end

local function miniPlaying(c, x, y, w, h, id)
  c:stroke(x, y, w, h, 2, 12)
  if Cards.isJoker(id) then
    c:text(x, y + 8, w, 28, "JK", UI.UI)
    Art.draw(c, "joker_40", x, y + h - 52, w, 40)
  else
    c:text(x + 4, y + 8, w - 8, 28, Cards.RANK_SHORT[Cards.playingRank(id)], UI.UI)
    suit(c, SUIT[Cards.playingSuit(id) + 1], 40, x + (w - 40) / 2, y + h - 52)
  end
end

-- A major arcanum by its number over a star; a minor by its rank over its suit.
local function miniTarot(c, x, y, w, h, card)
  c:stroke(x, y, w, h, 2, 12)
  if Cards.isMajor(card.id) then
    c:text(x + 2, y + 6, w - 4, 28, Cards.ROMAN[card.id + 1], UI.UI)
    c:star(x + w / 2, y + 58, 17)
  else
    c:text(x + 2, y + 6, w - 4, 24, Cards.RANK_WORDS[Cards.tarotRank(card.id)], UI.TILE, { regular = true })
    suit(c, TAROT_SUIT[Cards.tarotSuit(card.id) + 1], 40, x + (w - 40) / 2, y + 36)
  end
  if card.reversed then c:text(x + 2, y + h - 28, w - 4, 22, "REV", UI.TILE) end
end

--- The strip of earlier draws, newest on the left.
function CardArt.earlier(c, deck, tarot, top)
  if #deck.history == 0 then return end
  UI.label(c, top, "EARLIER")
  for i = 1, #deck.history do
    local d = deck.history[#deck.history + 1 - i]
    local x = UI.MARGIN + 10 + (i - 1) * 88
    if tarot then miniTarot(c, x, top + 30, 76, 112, d) else miniPlaying(c, x, top + 30, 76, 106, d.id) end
  end
end

return CardArt
