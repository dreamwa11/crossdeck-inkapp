-- Dice from the reader's own random source: rng(n) gives 0 to n - 1, each as
-- likely as the next, which is what every rule in core/ takes. math.random is
-- not used: nothing says how the reader seeds it, and a reader that starts the same
-- way each time would roll the same dice.

local LIMIT = 1 << 24

return function(n)
  if n <= 1 then return 0 end
  -- Numbers past the last whole run of n would favour the low faces.
  local top = LIMIT - LIMIT % n
  while true do
    local a, b, c = ctx.random:bytes(3):byte(1, 3)
    local v = (a << 16) | (b << 8) | c
    if v < top then return v % n end
  end
end
