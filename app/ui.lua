-- Drawing for CrossDeck's screens, and the pieces they share: the header, keys
-- and the bottom bar. After the KOReader plugin's ui.lua, whose names it keeps so
-- that its screens carry over.
--
-- What the reader allows shapes the look (docs/platform.md): text is only ever
-- black, so nothing has white words on black; there is no grey; large black
-- areas leave ghosts. A key that is the main one, or on, has a thick edge and bold
-- words; one with nothing to do has a thin edge. Of about 1024 drawing commands a
-- screen, the rest are dropped, so shapes are drawn as few of them.

local UI = {}

-- Text sizes, by CrossDeck's names. The first three are the system's own fonts.
UI.TILE, UI.BUTTON, UI.UI, UI.DISPLAY, UI.LARGE, UI.HUGE = 16, 17, 20, 26, 46, 68
UI.MARGIN = 16
UI.HEADER_H = 66
UI.BAR_H = 56
UI.PAPER = { fill = true, color = 0 }

local floor, max, min = math.floor, math.max, math.min
local function round(v) return floor(v + 0.5) end

-- ---- the canvas ------------------------------------------------------------------

local Canvas = { W = 480, H = 800 }
Canvas.__index = Canvas
UI.Canvas = Canvas

function Canvas.new()
  local c = setmetatable({ spots = {} }, Canvas)
  -- The X4 Pro has a touch screen; the X4 Classic only buttons.
  c.touch = ctx.input ~= nil and ctx.input.pointer == true
  return c
end

function Canvas:start(g, screen)
  self.g, self.screen, self.spots, self.defaultFocus = g, screen, {}, nil
end

local fonts = {}
local function font(size)
  if size <= UI.BUTTON then return ctx.fonts.small end
  if size <= UI.UI then return ctx.fonts.medium end
  if size <= UI.DISPLAY then return ctx.fonts.large end
  -- Larger ones may come as the nearest the reader has, so always measure.
  fonts[size] = fonts[size] or ctx.fonts:size(round(size)) or ctx.fonts.large
  return fonts[size]
end

-- Bold is the same words again a pixel over, and once more when they are large;
-- `regular` has them once.
local function extra(size, regular) return regular and 0 or size >= UI.DISPLAY and 2 or 1 end

function Canvas:textWidth(s, size, regular)
  return font(size):measure(s) + extra(size, regular)
end

--- The largest of `sizes` at which `s` fits `width`, else the smallest.
function Canvas:fit(s, width, sizes, regular)
  for _, z in ipairs(sizes) do
    if self:textWidth(s, z, regular) <= width then return z end
  end
  return sizes[#sizes]
end

-- Without its last character, which may be several bytes.
local function shorter(s) return (s:gsub("[^\128-\191][\128-\191]*$", "")) end

--- One line in a box, centred, or align = "left" or "right". Too long a line
-- ends in "..".
function Canvas:text(x, y, w, h, s, size, opts)
  opts = opts or {}
  if s == "" then return end
  local f = font(size)
  if self:textWidth(s, size, opts.regular) > w then
    repeat s = shorter(s) until s == "" or self:textWidth(s .. "..", size, opts.regular) <= w
    s = s .. ".."
  end
  local tw = self:textWidth(s, size, opts.regular)
  local X = opts.align == "left" and x or opts.align == "right" and x + w - tw or x + (w - tw) / 2
  local Y = round(y + (h - f.line_height) / 2)
  X = round(X)
  for i = 0, extra(size, opts.regular) do self.g:text(X + i, Y, s, { font = f }) end
end

-- How wide each word is, so that a page of text does not ask the reader for the same
-- word again and again.
local widths, kept = {}, 0
local function wordWidth(f, size, word)
  local of = widths[size]
  if not of then
    of = {}
    widths[size] = of
  end
  if not of[word] then
    if kept > 600 then
      widths, kept, of = { [size] = {} }, 0, nil
      of = widths[size]
    end
    of[word], kept = f:measure(word), kept + 1
  end
  return of[word]
end

--- `s` broken into lines no wider than `w`. "\n" starts a new one.
function Canvas:wrap(s, w, size, regular)
  local f, out = font(size), {}
  local space = wordWidth(f, size, " ")
  w = w - extra(size, regular)
  for part in (s .. "\n"):gmatch("([^\n]*)\n") do
    local line, now = {}, 0
    for whole in part:gmatch("[^ ]+") do
      local word, ww = whole, wordWidth(f, size, whole)
      local full = #line > 0 and now + space + ww
      -- The words of a line add up to a little less or more than the line itself.
      if full and math.abs(full - w) <= 2 * #line + 2 then full = f:measure(table.concat(line, " ") .. " " .. word) end
      if full and full > w then
        out[#out + 1] = table.concat(line, " ")
        line, now = {}, 0
      end
      -- A word wider than the line is broken where it must be.
      while ww > w do
        local n = utf8.len(word)
        local fits = max(1, floor(n * w / ww))
        while fits > 1 and f:measure(word:sub(1, utf8.offset(word, fits + 1) - 1)) > w do fits = fits - 1 end
        if fits >= n then break end
        local cut = utf8.offset(word, fits + 1)
        out[#out + 1] = word:sub(1, cut - 1)
        word = word:sub(cut)
        ww = f:measure(word)
      end
      now = now + ww + (#line > 0 and space or 0)
      line[#line + 1] = word
    end
    out[#out + 1] = table.concat(line, " ")
  end
  return out
end

local function lineStep(size) return font(size).line_height + 3 end

--- How tall `para` would be.
function Canvas:height(s, w, size, opts)
  return #self:wrap(s, w, size, opts and opts.regular) * lineStep(size)
end

--- Wrapped text from the top of its box, as many lines as fit (all with no `h`).
-- Returns its height.
function Canvas:para(x, y, w, h, s, size, opts)
  opts = opts or {}
  local step = lineStep(size)
  local lines = self:wrap(s, w, size, opts.regular)
  local fits = h and max(1, floor(h / step)) or #lines
  for i = 1, min(#lines, fits) do
    local l = (i == fits and #lines > fits) and lines[i] .. ".." or lines[i]
    self:text(x, y + (i - 1) * step, w, step, l, size, opts)
  end
  return min(#lines, fits) * step
end

function Canvas:stroke(x, y, w, h, lw, r)
  local X, Y = round(x), round(y)
  self.g:rect(X, Y, round(x + w) - X, round(y + h) - Y, { line_width = lw, radius = r and round(r) or 0 })
end

function Canvas:black(x, y, w, h, r)
  local X, Y = round(x), round(y)
  self.g:rect(X, Y, round(x + w) - X, round(y + h) - Y, { fill = true, radius = r and round(r) or 0 })
end

function Canvas:paper(x, y, w, h)
  local X, Y = round(x), round(y)
  self.g:rect(X, Y, round(x + w) - X, round(y + h) - Y, UI.PAPER)
end

--- The same outline in white, on black.
function Canvas:strokeWhite(x, y, w, h, lw)
  self.g:rect(round(x), round(y), round(w), round(h), { line_width = lw, color = 0 })
end

function Canvas:line(x1, y1, x2, y2, lw)
  self.g:line(round(x1), round(y1), round(x2), round(y2), { line_width = lw or 1 })
end

-- ---- shapes ----------------------------------------------------------------------

-- CrossDeck's dice outlines, on a 512 square.
local DICE = {
  d4 = { 256, 40, 484, 446, 28, 446 },
  d8 = { 256, 22, 490, 256, 256, 490, 22, 256 },
  d10 = { 256, 22, 484, 220, 256, 490, 28, 220 },
  d12 = { 256, 32, 484, 198, 397, 466, 115, 466, 28, 198 },
  d20 = { 256, 16, 464, 136, 464, 376, 256, 496, 48, 376, 48, 136 },
}

--- A die's outline in a square: "d4" to "d20", "d6" and "d100".
function Canvas:die(name, x, y, size)
  local lw = max(2, round(size / 17))
  if name == "d6" then
    self:stroke(x + size * 0.08, y + size * 0.08, size * 0.84, size * 0.84, lw, size * 0.15)
  elseif name == "d100" then
    self.g:circle(round(x + size / 2), round(y + size / 2), round(size * 0.46), { line_width = lw })
  else
    local pts = {}
    for i, v in ipairs(DICE[name]) do pts[i] = round((i % 2 == 1 and x or y) + v * size / 512) end
    self.g:polygon(pts, { line_width = lw })
  end
end

--- A clock: a circle of slices, clockwise from twelve, the filled ones black.
function Canvas:clockFace(cx, cy, r, slices, filled)
  local g = self.g
  cx, cy, r = round(cx), round(cy), round(r)
  local per = 2 * math.pi / slices
  local function at(a, rr) return round(cx + rr * math.sin(a)), round(cy - rr * math.cos(a)) end
  for s = 0, filled - 1 do
    local pts, steps = { cx, cy }, 32 // slices + 2
    for i = 0, steps do
      pts[#pts + 1], pts[#pts + 2] = at((s + i / steps) * per, r)
    end
    g:polygon(pts, { fill = true })
  end
  -- Between two filled slices the edge is white.
  for s = 0, slices - 1 do
    local x, y = at(s * per, r - 1)
    local white = s < filled and (s > 0 or filled == slices)
    g:line(cx, cy, x, y, { line_width = 2, color = white and 0 or nil })
  end
  g:circle(cx, cy, r, { line_width = 3 })
end

--- A track's boxes, each with its ticks: one, two or three strokes, and four
-- fill it.
function Canvas:trackBoxes(x, y, w, h, ticks, length)
  local gap = 4
  local bw = (w - 9 * gap) / 10
  for b = 0, length - 1 do
    local bx, k = x + b * (bw + gap), ticks - b * 4
    if k >= 4 then
      self:black(bx, y, bw, h, 4)
    else
      self:stroke(bx, y, bw, h, 2, 4)
      local l, r, t, e = bx + 6, bx + bw - 7, y + 6, y + h - 7
      if k >= 1 then self:line(l, t, r, e, 3) end
      if k >= 2 then self:line(r, t, l, e, 3) end
      if k >= 3 then self:line(l, (t + e) / 2, r, (t + e) / 2, 3) end
    end
  end
end

--- An eight-pointed star.
function Canvas:star(cx, cy, r)
  local pts = {}
  for i = 0, 15 do
    local a, rr = i * math.pi / 8, i % 2 == 0 and r or r * 0.46
    pts[#pts + 1] = round(cx + rr * math.sin(a))
    pts[#pts + 1] = round(cy - rr * math.cos(a))
  end
  self.g:polygon(pts, { fill = true })
end

--- Lines on a square of 240 (icons.lua), fitted to `size`.
function Canvas:strokes(lines, x, y, size, lw)
  for _, l in ipairs(lines) do
    local pts = {}
    for i, v in ipairs(l) do pts[i] = round((i % 2 == 1 and x or y) + v * size / 240) end
    self.g:polyline(pts, { line_width = lw or 3 })
  end
end

-- ---- touch and buttons -----------------------------------------------------------

--- What a tap in this box does. `nofocus` keeps it off the ring's path (a box
-- that repeats a key).
function Canvas:hot(x, y, w, h, fn, nofocus)
  self.spots[#self.spots + 1] = { x = x, y = y, w = w, h = h, fn = fn, nofocus = nofocus }
end

function Canvas:tap(x, y)
  -- The last one drawn is on top.
  for i = #self.spots, 1, -1 do
    local s = self.spots[i]
    if x >= s.x and x < s.x + s.w and y >= s.y and y < s.y + s.h then return s.fn() end
  end
end

local function centre(s) return s.x + s.w / 2, s.y + s.h / 2 end

-- The key the ring is on: the same box if it is still there, else the nearest,
-- else the screen's main key, else the first.
function Canvas:focused()
  local all, f = {}, self.screen.focus
  for _, s in ipairs(self.spots) do
    if not s.nofocus then all[#all + 1] = s end
  end
  if not f then
    local d = self.defaultFocus
    for _, s in ipairs(all) do
      if d and s.x == d.x and s.y == d.y then return s, all end
    end
    return all[1], all
  end
  local best, bestD
  for _, s in ipairs(all) do
    if s.x == f.x and s.y == f.y and s.w == f.w and s.h == f.h then return s, all end
    local ax, ay = centre(s)
    local bx, by = centre(f)
    local d = math.abs(ax - bx) + math.abs(ay - by)
    if not bestD or d < bestD then best, bestD = s, d end
  end
  return best, all
end

function Canvas:drawFocus()
  if self.touch then return end
  local s = self:focused()
  if not s then return end
  self.screen.focus = { x = s.x, y = s.y, w = s.w, h = s.h }
  self:stroke(s.x - 6, s.y - 6, s.w + 12, s.h + 12, 3, 14)
end

function Canvas:press()
  local s = self.screen and self:focused()
  if s then s.fn() end
end

-- The nearest key that way; a step sideways counts three times as far, so a row is
-- followed before a jump.
function Canvas:move(dir)
  if not self.screen then return end
  local from, all = self:focused()
  if not from then return end
  local upright = dir == "up" or dir == "down"
  local fx, fy = centre(from)
  local best, bestScore
  for _, s in ipairs(all) do
    if s ~= from then
      local ahead
      if dir == "up" then ahead = from.y - (s.y + s.h)
      elseif dir == "down" then ahead = s.y - (from.y + from.h)
      elseif dir == "left" then ahead = from.x - (s.x + s.w)
      else ahead = s.x - (from.x + from.w) end
      if ahead > -4 then
        local sx, sy = centre(s)
        local side = 0
        if upright then
          if s.x + s.w <= from.x or s.x >= from.x + from.w then side = math.abs(sx - fx) end
        elseif s.y + s.h <= from.y or s.y >= from.y + from.h then
          side = math.abs(sy - fy)
        end
        local score = max(ahead, 0) + 3 * side
        if not bestScore or score < bestScore then best, bestScore = s, score end
      end
    end
  end
  if best then
    self.screen.focus = { x = best.x, y = best.y, w = best.w, h = best.h }
    ctx:invalidate()
  end
end

-- ---- shared pieces ---------------------------------------------------------------

--- A key: a thick edge and bold words when it is the main one or `on`.
function UI.key(c, x, y, w, h, label, on, fn, sizes)
  c:stroke(x, y, w, h, on and 4 or 2, 10)
  c:text(x + 4, y, w - 8, h, label, c:fit(label, w - 12, sizes or { UI.BUTTON }))
  if fn then c:hot(x, y, w, h, fn) end
end

--- The same with nothing to do now: a thin edge, and no tap.
function UI.keyOff(c, x, y, w, h, label, sizes)
  c:stroke(x, y, w, h, 1, 10)
  c:text(x + 4, y, w - 8, h, label, c:fit(label, w - 12, sizes or { UI.BUTTON }, true), { regular = true })
end

--- The screen's name over a rule. `chip` = { text, fn } is a switch at the
-- right; `right` a plain line there instead.
function UI.header(c, title, right, chip)
  c:text(UI.MARGIN, 8, c.W - 2 * UI.MARGIN, 50, title, UI.DISPLAY, { align = "left" })
  c:black(UI.MARGIN, UI.HEADER_H - 4, c.W - 2 * UI.MARGIN, 4)
  if chip then
    local w = c:textWidth(chip[1], UI.BUTTON) + 32
    UI.key(c, c.W - UI.MARGIN - w, 9, w, 44, chip[1], false, chip[2])
  elseif right then
    c:text(c.W / 2, 8, c.W / 2 - UI.MARGIN, 50, right, UI.BUTTON, { align = "right" })
  end
end

--- Back, a quiet key and the main one, along the bottom. Without `mainOn` the
-- main key has nothing to do yet; "plain" makes it a second quiet one.
function UI.bottomBar(c, left, leftFn, main, mainFn, mainOn)
  local m, bw, gap = UI.MARGIN, 52, 10
  local y = c.H - UI.BAR_H - 12
  local kw = (c.W - 2 * m - bw - 2 * gap) // 2
  local x = m + bw + gap
  c:stroke(m, y, bw, UI.BAR_H, 2, 10)
  c.g:polyline({ m + 31, y + 17, m + 20, y + 28, m + 31, y + 39 }, { line_width = 4 })
  c:hot(m, y, bw, UI.BAR_H, function() require("nav").pop() end)
  if left then UI.key(c, x, y, kw, UI.BAR_H, left, false, leftFn, { UI.UI, UI.BUTTON }) end
  if main then
    x = x + kw + gap
    if mainOn then
      UI.key(c, x, y, kw, UI.BAR_H, main, mainOn ~= "plain", mainFn, { UI.UI, UI.BUTTON })
      c.defaultFocus = { x = x, y = y }
    else
      UI.keyOff(c, x, y, kw, UI.BAR_H, main, { UI.UI })
    end
  end
end

--- A section's name, with a rule running to the right edge.
function UI.label(c, y, s)
  local w = c:textWidth(s, UI.TILE, true)
  c:text(UI.MARGIN, y, w + 4, 22, s, UI.TILE, { align = "left", regular = true })
  c:black(UI.MARGIN + w + 12, y + 10, c.W - 2 * UI.MARGIN - w - 12, 2)
end

--- A card with a double edge, as CrossDeck draws its decks.
function UI.card(c, x, y, w, h)
  c:stroke(x, y, w, h, 2, 12)
  c:stroke(x + 5, y + 5, w - 10, h - 10, 1, 9)
end

--- Keys side by side, each as wide as its words ask with the same room around them:
-- { label =, under =, on =, off =, fn = }. `under` is a second line.
function UI.row(c, x, y, w, h, gap, keys)
  local pad, wide = w - (#keys - 1) * gap, {}
  for i, k in ipairs(keys) do
    wide[i] = c:textWidth(k.label, UI.BUTTON, k.under ~= nil)
    if k.under then wide[i] = max(wide[i], c:textWidth(k.under, UI.BUTTON)) end
    pad = pad - wide[i]
  end
  for i, k in ipairs(keys) do
    local kw = i == #keys and UI.MARGIN + w - x or floor(wide[i] + pad / #keys)
    if k.under then
      c:stroke(x, y, kw, h, k.on and 4 or 2, 10)
      c:text(x + 2, y + 3, kw - 4, h / 2, k.label, UI.TILE, { regular = true })
      c:text(x + 2, y + h / 2 - 2, kw - 4, h / 2, k.under, UI.BUTTON)
      c:hot(x, y, kw, h, k.fn)
    elseif k.off then
      UI.keyOff(c, x, y, kw, h, k.label)
    else
      UI.key(c, x, y, kw, h, k.label, k.on, k.fn)
    end
    x = x + kw + gap
  end
end

--- Where each page of `count` entries starts, when height(i) is an entry's and `room`
-- a page's.
function UI.paginate(count, room, height)
  local starts, used = {}, room
  for i = 1, count do
    local h = height(i)
    if used + h > room then
      starts[#starts + 1], used = i, 0
    end
    used = used + h
  end
  return starts
end

--- Words from outside (a file, the keyboard) as the reader can draw them: whole letters
-- only, and no control characters.
function UI.clean(s)
  if not utf8.len(s) then
    local out, at = {}, 1
    while at <= #s do
      local good, bad = utf8.len(s, at)
      if good then
        out[#out + 1] = s:sub(at)
        break
      end
      out[#out + 1] = s:sub(at, bad - 1) .. "?"
      at = bad + 1
    end
    s = table.concat(out)
  end
  return (s:gsub("[\0-\31\127]", " "))
end

--- Asks for a name on the reader's own keyboard: fn(words), or nothing when it is left.
-- False when there is no keyboard to ask with.
function UI.askText(title, now, fn)
  if not (ctx.input and ctx.input.text) then return false end
  local ok = pcall(function()
    ctx.input:text({ title = title, text = now or "", max_bytes = 48 }, function(_, s)
      if type(s) == "string" then fn(UI.clean(s)) end
      require("nav").refresh(true)
    end)
  end)
  return ok
end

--- A question in a box over the screen: `yes` does it, Back or Cancel does not.
function UI.ask(question, yes, fn)
  local Nav = require("nav")
  Nav.push({
    over = true,
    draw = function(_, c)
      local x, y, w, h = 40, 300, c.W - 80, 180
      -- The page under it takes no taps.
      c:hot(0, 0, c.W, c.H, function() end, true)
      c:paper(x, y, w, h)
      c:stroke(x, y, w, h, 3, 14)
      c:text(x + 12, y + 20, w - 24, 60, question, UI.UI)
      local kw = (w - 48) // 2
      UI.key(c, x + 16, y + h - 72, kw, 56, "CANCEL", false, Nav.pop, { UI.UI })
      UI.key(c, x + 32 + kw, y + h - 72, kw, 56, yes, true, function()
        Nav.pop()
        fn()
      end, { UI.UI })
    end,
  })
end

return UI
