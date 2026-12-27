-- Dice from the reader's own random source. math.random is not used: nothing says how
-- the reader seeds it, and one that starts the same way each time would roll the same dice.

local Rng = {}

local LIMIT = 1 << 24

--- 0 to n - 1, each as likely as the next, which is what every rule in core/ takes.
function Rng.roll(n)
  if n <= 1 then return 0 end
  -- Numbers past the last whole run of n would favour the low faces.
  local top = LIMIT - LIMIT % n
  while true do
    local a, b, c = ctx.random:bytes(3):byte(1, 3)
    local v = (a << 16) | (b << 8) | c
    if v < top then return v % n end
  end
end

--- A number from 1 to about 2^31, for a map or a shuffle that has to come out the same again.
function Rng.seed() return 1 + Rng.roll(46340) * 46341 + Rng.roll(46341) end

return Rng
