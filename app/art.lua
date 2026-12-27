-- CrossDeck's card pictures. In an app from the store they are packaged images; in
-- one copied to the card they are base64 lines of data/art_*.txt, and only the one that is
-- drawn is read. A reader that can do neither gets framed names (cardart.lua).

local INDEX = require("artindex")

local Art = {}

local MOST = 7        -- the reader holds 8 at once
local got, order = {}, {} -- name -> picture or false; the one used longest ago first

local function where(name)
  local i = INDEX.small.at[name]
  if i then return "art_small.txt", INDEX.small.stride, i end
  local size, id = name:match("^(%a+)_(%d%d)$")
  local n = INDEX[size].a_file
  id = tonumber(id)
  return "art_" .. size .. (id // n + 1) .. ".txt", INDEX[size].stride, id % n
end

local function read(name)
  local P = ctx.package
  if not P then return nil end
  local ok, img = pcall(function() return P:image(name) end)
  if ok and img then return img end
  if not (ctx.capabilities and ctx.capabilities.image_decode) then return nil end
  local file, stride, at = where(name)
  local f = P:open_text(file, { max_line_bytes = 65536 })
  if not f or type(f) == "string" then return nil end
  f:seek(at * stride)
  local line = f:read_line()
  f:close()
  return line and ctx.image:decode((ctx.base64:decode((line:gsub(" +$", "")))))
end

--- The picture, or nil.
function Art.get(name)
  if got[name] == nil then
    if #order >= MOST then
      local old = table.remove(order, 1)
      if got[old] then got[old]:release() end
      got[old] = nil
    end
    local ok, img = pcall(read, name)
    got[name] = ok and img or false
    require("memory").tidy() -- its text was several KB
  else
    for i, n in ipairs(order) do
      if n == name then
        table.remove(order, i)
        break
      end
    end
  end
  order[#order + 1] = name
  return got[name] or nil
end

--- Draws one in the middle of a box, upside down when `turned`. False when there is none.
function Art.draw(c, name, x, y, w, h, turned)
  local img = Art.get(name)
  if not img then return false end
  local X, Y = math.floor(x + (w - img.width) / 2 + 0.5), math.floor(y + (h - img.height) / 2 + 0.5)
  if turned and ctx.capabilities and ctx.capabilities.image_transform then
    c.g:image(img, X, Y, { rotate = 180 })
  else
    c.g:image(img, X, Y)
  end
  return true
end

--- Lets them all go, when a tool that draws them closes.
function Art.release()
  for _, n in ipairs(order) do
    if got[n] then got[n]:release() end
  end
  got, order = {}, {}
end

return Art
