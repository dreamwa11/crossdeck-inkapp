-- Keeps the reader's small memory from filling with what is no longer used. Left alone, Lua
-- lets the leavings grow to the size of everything in use before it clears them, which here can be
-- more than there is; and it stops the app if it runs out at the wrong moment.

local Memory = {}

local after = 0 -- bytes in use after the last clearing

--- Clears now: before something large is read, and when a tool opens or closes.
function Memory.clear()
  pcall(function()
    ctx.gc:collect()
    after = ctx.gc:count()
  end)
end

--- Clears once 48 KB has been left lying about. After every touch and redraw.
function Memory.tidy()
  local ok, now = pcall(function() return ctx.gc:count() end)
  if ok and type(now) == "number" and now > after + 48 * 1024 then Memory.clear() end
end

return Memory
