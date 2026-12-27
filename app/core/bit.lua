-- The bit operations the rules use, as LuaJIT's `bit` gives them: signed 32-bit
-- results. Written so that it is right whether the reader's Lua has
-- 32-bit or 64-bit integers (hexadecimal constants wrap, so with 32 bits the
-- two masks below become -1 and 0 and change nothing).

local bit = {}

function bit.tobit(x)
  x = math.tointeger(x) or math.floor(x)
  x = x & 0xFFFFFFFF
  if x >= 0x80000000 then x = x - 0x100000000 end
  return x
end

function bit.bxor(a, b) return bit.tobit(a ~ b) end
function bit.lshift(a, n) return bit.tobit(a << n) end
function bit.rshift(a, n) return bit.tobit((a & 0xFFFFFFFF) >> n) end

--- The remainder of a 32-bit number read as unsigned. The rules write it
-- `x % 4294967296 % n`, but the reader's integers may stop at 2147483647, and
-- 4294967296 is then a float with only 24 good bits. For n below 2^30.
function bit.umod(x, n)
  if x >= 0 then return x % n end
  return ((x & 0x7FFFFFFF) % n + 0x7FFFFFFF % n + 1) % n
end

return bit
