-- About and credits, a page at a time. The words are in credits.lua.

local Nav = require("nav")
local UI = require("ui")

local About = {}
About.__index = About

function About.new() return setmetatable({ at = 1 }, About) end

local BODY, STEP = UI.BUTTON, 24

-- Lines of { text, bold }, broken into pages; a heading never ends one.
local function pages(c, room)
  local all, now = {}, {}
  local fits = room // STEP
  for _, part in ipairs(require("credits")) do
    local lines = c:wrap(part[2], c.W - 2 * UI.MARGIN, BODY, true)
    if #now > 0 and #now + 1 + math.min(#lines, 3) > fits then
      all[#all + 1], now = now, {}
    end
    now[#now + 1] = { part[1], true }
    for _, l in ipairs(lines) do
      if #now >= fits then all[#all + 1], now = now, {} end
      now[#now + 1] = { l }
    end
    if #now < fits then now[#now + 1] = { "" } end
  end
  all[#all + 1] = now
  return all
end

function About:page(dir)
  self.at = (self.at - 1 + dir) % (self.count or 1) + 1
  Nav.refresh()
end

function About:draw(c)
  local top = UI.HEADER_H + 14
  self.pages = self.pages or pages(c, c.H - UI.BAR_H - 24 - top)
  self.count = #self.pages
  UI.header(c, "ABOUT", self.at .. "/" .. self.count)
  for i, l in ipairs(self.pages[self.at]) do
    c:text(UI.MARGIN, top + (i - 1) * STEP, c.W - 2 * UI.MARGIN, STEP, l[1], BODY,
      { align = "left", regular = not l[2] })
  end
  local last = self.at == self.count
  UI.bottomBar(c, nil, nil, last and "FIRST" or "NEXT", function() self:page(1) end, true)
end

return About
