-- The CrossDeck menu: a tile for each tool, with a small picture, its name and a
-- line on where it stands. After the KOReader plugin's homescreen.lua.

local Nav = require("nav")
local Store = require("store")
local UI = require("ui")
local TOOLS = require("tools")

local Home = {}
Home.__index = Home

function Home.new() return setmetatable({}, Home) end

-- Every tool's small picture, in a square.
local function spade(c, cx, cy, s)
  local g = c.g
  local function p(...)
    local t = { ... }
    for i, v in ipairs(t) do t[i] = math.floor((i % 2 == 1 and cx or cy) + v * s + 0.5) end
    return t
  end
  g:polygon(p(0, -1, 0.95, 0.25, -0.95, 0.25), { fill = true })
  local r = math.floor(s * 0.5 + 0.5)
  g:circle(math.floor(cx - s * 0.47 + 0.5), math.floor(cy + s * 0.3 + 0.5), r, { fill = true })
  g:circle(math.floor(cx + s * 0.47 + 0.5), math.floor(cy + s * 0.3 + 0.5), r, { fill = true })
  g:polygon(p(0, 0.2, 0.35, 1.05, -0.35, 1.05), { fill = true })
end

local PICTURE = {}

function PICTURE.cards(c, x, y, s)
  local w, h = s * 0.48, s * 0.7
  c:stroke(x + s * 0.1, y + s * 0.05, w, h, 3, 6)
  c:paper(x + s * 0.4, y + s * 0.24, w, h)
  c:stroke(x + s * 0.4, y + s * 0.24, w, h, 3, 6)
  spade(c, x + s * 0.4 + w / 2, y + s * 0.24 + h / 2, s * 0.15)
end

function PICTURE.tarot(c, x, y, s)
  local w, h = s * 0.6, s * 0.94
  local cx, cy = x + s / 2, y + s * 0.5
  c:stroke(cx - w / 2, y + s * 0.03, w, h, 3, 6)
  local pts = {}
  for i = 0, 15 do
    local a, r = i * math.pi / 8, s * (i % 2 == 0 and 0.24 or 0.11)
    pts[#pts + 1] = math.floor(cx + r * math.sin(a) + 0.5)
    pts[#pts + 1] = math.floor(cy - r * math.cos(a) + 0.5)
  end
  c.g:polygon(pts, { fill = true })
end

function PICTURE.dice(c, x, y, s)
  c:die("d20", x + s * 0.02, y + s * 0.04, s * 0.56)
  c:text(x + s * 0.02, y + s * 0.04, s * 0.56, s * 0.56, "20", UI.BUTTON)
  c:die("d6", x + s * 0.52, y + s * 0.44, s * 0.5)
  c:text(x + s * 0.52, y + s * 0.44, s * 0.5, s * 0.5, "6", UI.BUTTON)
end

function PICTURE.oracle(c, x, y, s)
  local cx, cy, r = math.floor(x + s / 2), math.floor(y + s * 0.42), math.floor(s * 0.36)
  local function p(v) return math.floor(v + 0.5) end
  c.g:circle(cx, cy, r, { line_width = 3 })
  c.g:arc(cx, cy, p(r * 0.68), 190, 260, { line_width = 3 })
  c.g:polygon({ p(cx - s * 0.22), p(y + s * 0.8), p(cx + s * 0.22), p(y + s * 0.8),
    p(cx + s * 0.34), p(y + s * 0.96), p(cx - s * 0.34), p(y + s * 0.96) }, { fill = true })
end

function PICTURE.clocks(c, x, y, s) c:clockFace(x + s / 2, y + s / 2, s * 0.42, 6, 4) end

for _, id in ipairs({ "hp", "prompts", "turns", "map" }) do
  PICTURE[id] = function(c, x, y, s) c:strokes(require("icons")[id], x + s * 0.06, y + s * 0.06, s * 0.88) end
end

-- `Home.all` (the tests' mockup of the finished menu) shows the unmade ones too.
local function shown()
  local out = {}
  for _, t in ipairs(TOOLS) do
    if t.file or Home.all then out[#out + 1] = t end
  end
  return out
end

function Home:draw(c)
  local m = UI.MARGIN
  UI.header(c, "CROSSDECK")
  local tools = shown()
  local gap, top = 12, UI.HEADER_H + 16
  local cols = #tools > 4 and 3 or 2
  local w = (c.W - 2 * m - (cols - 1) * gap) // cols
  local barY = c.H - UI.BAR_H - 12
  local h = (barY - 16 - top - 2 * gap) // 3
  for i, t in ipairs(tools) do
    local x, y = m + (i - 1) % cols * (w + gap), top + (i - 1) // cols * (h + gap)
    c:stroke(x, y, w, h, 2, 14)
    local s = math.min(w - 40, h - 88)
    PICTURE[t.id](c, x + (w - s) / 2, y + 12, s)
    local name = t.title:upper()
    c:text(x + 4, y + h - 68, w - 8, 30, name, c:fit(name, w - 10, { UI.UI, UI.BUTTON }))
    c:text(x + 6, y + h - 36, w - 12, 24, Store.status(t.id) or t.blank, UI.TILE, { regular = true })
    c:hot(x, y, w, h, function() if t.file then Nav.push(require(t.file).new()) end end)
  end
  UI.key(c, m, barY, c.W - 2 * m, UI.BAR_H, "ABOUT AND CREDITS", false,
    function() Nav.push(require("about").new()) end, { UI.UI })
end

return Home
