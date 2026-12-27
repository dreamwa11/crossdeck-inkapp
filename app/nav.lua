-- The screens open now, the last on top, and what a touch or a button does.
-- A screen is a table with draw(self, c), and may have back(self) (true: it
-- dealt with Back itself), page(self, dir) for the page buttons and swipes, and
-- opened(self), called once it is on top; closed(self), once it is gone; and over = true
-- when it is a box on top of the one before.

local Canvas = require("ui").Canvas
local Memory = require("memory")

local Nav = {}
local stack, canvas = {}, Canvas.new()

function Nav.top() return stack[#stack] end

-- A new screen gets a full refresh, which clears the ghost of the old one.
function Nav.refresh(full)
  if full then ctx:invalidate("full") else ctx:invalidate() end
end

function Nav.push(screen)
  stack[#stack + 1] = screen
  Nav.refresh(not screen.over)
  if screen.opened then screen:opened() end
end

function Nav.pop()
  local gone = table.remove(stack)
  if gone and gone.closed then gone:closed() end
  Nav.refresh(not (gone and gone.over))
end

function Nav.draw(g)
  g:clear(0)
  local first = #stack
  while first > 1 and stack[first].over do first = first - 1 end
  for i = first, #stack do
    canvas:start(g, stack[i])
    stack[i]:draw(canvas)
  end
  canvas:drawFocus()
  Memory.tidy()
end

local function back()
  local s = Nav.top()
  if s.back and s:back() then return true end
  if #stack == 1 then
    require("store").flush()
    return false
  end
  Nav.pop()
  return true
end

local function page(dir)
  local s = Nav.top()
  if s.page then s:page(dir) end
end

local DIR = { up = -1, left = -1, down = 1, right = 1 }

-- A press of a side button comes as several events: one of them counts.
local lastKey, lastMs
local function counts(ev)
  if ev.phase == "up" then return false end
  local ms = ev.time_ms or ctx.clock:millis()
  if ev.key == lastKey and ms - lastMs >= 0 and ms - lastMs < 250 then return false end
  lastKey, lastMs = ev.key, ms
  return true
end

local function handle(ev)
  -- A second tap can come before the screen it opened is drawn: the keys known
  -- then are still the old screen's.
  if canvas.screen ~= Nav.top() and ev.key ~= "back" then return true end
  if ev.type == "pointer" then
    if ev.phase ~= "up" then return true end
    local swipe = type(ev.gesture) == "string" and ev.gesture:match("^swipe_(%a+)")
    if swipe then
      if swipe == "left" then page(1) elseif swipe == "right" then page(-1) end
    else
      canvas:tap(ev.x, ev.y)
    end
  elseif ev.type == "key" then
    if ev.key == "back" then
      -- The host reads the answer to the release.
      if ev.phase ~= nil and ev.phase ~= "up" then return true end
      return back()
    end
    if not counts(ev) then return true end
    if ev.key == "ok" then
      canvas:press()
    elseif DIR[ev.key] then
      -- On a touch reader the two side buttons turn pages; without touch the
      -- four arrows move the ring.
      if canvas.touch then page(DIR[ev.key]) else canvas:move(ev.key) end
    end
  end
  return true
end

function Nav.input(ev)
  local answer = handle(ev)
  Memory.tidy()
  return answer
end

return Nav
