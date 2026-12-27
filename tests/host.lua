-- A stand-in for the part of the Licorice firmware that runs InkApps, for tests
-- without a reader. Written from the community's notes on the real one (docs/platform.md);
-- it is strict where they are, so that what would fail there fails here:
--   only the globals the reader gives, and require for the package's own files;
--   ctx.* and g:* are methods; file names as the reader takes them;
--   whole pixels; text that is only ever black; 60 points a shape;
--   1024 drawing commands a screen, the rest dropped.
-- sim.py starts it (in 32-bit Lua) and talks to it a line at a time.
-- Usage: lua32 host.lua APP_DIR METRICS.lua touch|buttons ttf|system [without: image,keyboard,files]

local APP, METRICS, INPUT, FONTS, WITHOUT = arg[1], dofile(arg[2]), arg[3], arg[4], arg[5] or ""
local function has(what) return not WITHOUT:find(what, 1, true) end
local MAX_COMMANDS, MAX_POINTS = 1024, 60
local out, commands, files, clock = {}, 0, {}, 100000
local invalid, asked, quit, seed = nil, nil, false, 1
local refuseWrites = false

local function json(v)
  local t = type(v)
  if t == "string" then
    return '"' .. v:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
  elseif t == "table" then
    local parts = {}
    if #v > 0 or next(v) == nil then
      for i, x in ipairs(v) do parts[i] = json(x) end
      return "[" .. table.concat(parts, ",") .. "]"
    end
    for k, x in pairs(v) do parts[#parts + 1] = json(tostring(k)) .. ":" .. json(x) end
    return "{" .. table.concat(parts, ",") .. "}"
  end
  return tostring(v)
end

local function methods(t)
  local m = {}
  for k, f in pairs(t) do
    m[k] = type(f) ~= "function" and f or function(self, ...)
      assert(self == m, "call " .. k .. " with a colon")
      return f(...)
    end
  end
  return m
end

-- ---- fonts -----------------------------------------------------------------------

local made = {}
local function font(px, height)
  if not made[px] then
    local f = { px = px, line_height = height, ascent = height * 4 // 5 }
    function f.measure(self, s)
      assert(self == f and type(s) == "string", "font:measure(s)")
      local w = 0
      for _, c in utf8.codes(s) do w = w + (METRICS[px][c] or METRICS[px][63]) end
      return (w + 50) // 100
    end
    made[px] = f
  end
  return made[px]
end
local fonts = methods({ small = font(17, 20), medium = font(20, 24), large = font(26, 30),
  size = function(n)
    assert(math.type(n) == "integer", "fonts:size takes whole pixels")
    if FONTS == "ttf" then
      assert(METRICS[n], "sim.py has no widths for " .. n .. " px: add it to SIZES")
      return font(n, n * 5 // 4)
    end
    return n >= 28 and font(26, 30) or n >= 23 and font(20, 24) or font(17, 20)
  end })

-- ---- drawing ---------------------------------------------------------------------

local OPTS = { line_width = true, fill = true, color = true, radius = true, font = true }
local function whole(...)
  for i, v in ipairs({ ... }) do
    assert(math.type(v) == "integer", "argument " .. i .. " is not a whole number: " .. tostring(v))
  end
end
local function emit(name, args, opts)
  commands = commands + 1
  if commands > MAX_COMMANDS then return end
  local o = {}
  for k, v in pairs(opts or {}) do
    assert(OPTS[k], "unknown option " .. tostring(k))
    o[k] = k == "font" and v.px or v
  end
  out[#out + 1] = json({ op = name, a = args, o = next(o) and o or { x = 0 } })
end
local function points(pts)
  assert(#pts % 2 == 0 and #pts >= 4, "points come in pairs")
  assert(#pts // 2 <= MAX_POINTS, #pts // 2 .. " points in one shape")
  whole(table.unpack(pts))
end
local g = {}
local function drawing(name, count)
  g[name] = function(self, ...)
    assert(self == g, "g:" .. name)
    local args = { ... }
    local opts = args[count + 1]
    args[count + 1] = nil
    assert(#args == count, "g:" .. name .. " takes " .. count .. " numbers")
    whole(table.unpack(args))
    emit(name, args, opts)
  end
end
drawing("rect", 4) drawing("line", 4) drawing("circle", 3) drawing("arc", 5)
function g:polygon(pts, opts) points(pts) emit("polygon", pts, opts) end
function g:polyline(pts, opts) points(pts) emit("polyline", pts, opts) end
function g:clear(c)
  assert(c == 0, "g:clear() without 0 paints the screen black")
  out = {}
  emit("clear", {}, nil)
end
function g:text(x, y, s, opts)
  whole(x, y)
  assert(type(s) == "string" and utf8.len(s), "text is not a UTF-8 string")
  assert(opts and opts.font and not opts.color, "text needs a font, and cannot have a colour")
  emit("text", { x, y, s }, opts)
end

-- ---- pictures: 1-bit PNGs, as base64 lines of the package's data files --------------

local images = 0
local B64 = {}
for i, c in utf8.codes("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/") do B64[string.char(c)] = i - 1 end
local function unbase64(s)
  assert(#s % 4 == 0 and not s:find("[^%w+/=]"), "not base64")
  local bytes = {}
  for a, b, c, d in s:gmatch("(.)(.)(.)(.)") do
    local v = (B64[a] << 18) | (B64[b] << 12) | ((B64[c] or 0) << 6) | (B64[d] or 0)
    bytes[#bytes + 1] = string.char(v >> 16, v >> 8 & 255, v & 255):sub(1, d ~= "=" and 3 or c ~= "=" and 2 or 1)
  end
  return table.concat(bytes)
end
local function decode(bytes)
  assert(bytes:sub(1, 8) == "\137PNG\r\n\26\n", "not a PNG")
  if images >= 8 then return nil, "limit_exceeded" end
  images = images + 1
  local w, h = string.unpack(">I4I4", bytes, 17)
  local img = { width = w, height = h, png = bytes }
  function img.release(self)
    assert(self == img and self.png, "released twice")
    self.png, images = nil, images - 1
  end
  return img
end
function g:image(img, x, y, opts)
  whole(x, y)
  assert(img.png, "this picture was released")
  for k, v in pairs(opts or {}) do assert(k == "rotate" and v == 180, "image option " .. k) end
  local hex = (img.png:gsub(".", function(c) return string.format("%02x", c:byte()) end))
  commands = commands + 1
  out[#out + 1] = json({ op = "image", a = { x, y, img.width, img.height }, o = { png = hex, rotate = opts and opts.rotate or 0 } })
end

local function openText(name, opts)
  assert(name:match("^[%w._-]+%.txt$") and #name >= 5, "data file name " .. name)
  local f = io.open(APP .. "/data/" .. name, "rb")
  if not f then return nil, "not_found" end
  assert(f:seek("end") <= 1048576, "open_text opens at most 1 MB")
  f:seek("set")
  return methods({
    seek = function(at) assert(math.type(at) == "integer") f:seek("set", at) end,
    read_line = function()
      local l = f:read("l")
      assert(not l or #l <= opts.max_line_bytes, "line too long")
      return l
    end,
    close = function() f:close() end,
  })
end

-- ---- ctx -------------------------------------------------------------------------

local user, typing = {}, nil -- the user's own files; what waits for the keyboard
local function nameOk(n)
  return type(n) == "string" and #n >= 1 and #n <= 64 and not n:find("[^a-z0-9._-]")
    and n:sub(1, 1) ~= "." and n:sub(-1) ~= "."
end
ctx = {
  api = { major = 2, minor = 33 },
  fonts = fonts,
  input = methods({ pointer = INPUT == "touch" or nil, text = has("keyboard") and function(opts, fn)
    assert(type(opts.title) == "string" and utf8.len(opts.text), "input:text({ title =, text = }, fn)")
    typing = fn
  end or nil }),
  capabilities = { image_decode = has("image"), image_transform = has("image") },
  image = methods({ decode = decode }),
  base64 = methods({ decode = unbase64 }),
  package = methods({ open_text = openText, image = function() return nil, "not_found" end }),
  gc = methods({ collect = function() collectgarbage() end, count = function() return math.ceil(collectgarbage("count") * 1024) end }),
  budget = methods({ extend = function() end }),
  files = has("files") and methods({
    path = "/AppFiles/crossdeck",
    list = function()
      local l = {}
      for n, s in pairs(user) do l[#l + 1] = { name = n, size = #s } end
      return l
    end,
    read = function(n, off, len)
      if not user[n] then return nil, "not_found" end
      assert(len <= 65536, "64 KB a read")
      return user[n]:sub(off + 1, off + len)
    end,
    write = function(n, s)
      assert(not n:find("/") and #n <= 64, "file name " .. n)
      user[n] = s
      return true
    end,
  }) or nil,
  storage = methods({
    read = function(n)
      if not nameOk(n) then return nil, "invalid_argument" end
      if files[n] == nil then return nil, "not_found" end
      return files[n]
    end,
    write = function(n, s)
      assert(nameOk(n), "file name " .. tostring(n))
      assert(type(s) == "string" and #s <= 262144, "what is written is not a string, or too long")
      if refuseWrites then return nil, "io_error" end
      files[n] = s
      return true
    end,
  }),
  clock = methods({ millis = function() return clock end }),
  random = methods({ bytes = function(n)
    local b = {}
    for i = 1, n do
      seed = 16807 * (seed % 127773) - 2836 * (seed // 127773)
      if seed <= 0 then seed = seed + 2147483647 end
      b[i] = string.char(seed // 1024 % 256)
    end
    return table.concat(b)
  end }),
}
function ctx.invalidate(self, how)
  assert(self == ctx and (how == nil or how == "full"), "ctx:invalidate()")
  invalid = how or invalid or "part"
end

-- ---- the app ---------------------------------------------------------------------

local env = { ctx = ctx }
for _, k in ipairs({ "_VERSION", "assert", "coroutine", "error", "getmetatable", "ipairs", "math", "next", "pairs",
  "pcall", "rawequal", "rawget", "rawlen", "rawset", "select", "setmetatable", "string", "table", "tonumber",
  "tostring", "type", "utf8", "warn", "xpcall" }) do env[k] = _G[k] end
env.math = setmetatable({ random = function() error("math.random: use rng.lua") end }, { __index = math })
env._G = env
setmetatable(env, { __index = function(_, k) error("no global " .. tostring(k) .. " on the reader", 2) end })
for _, k in ipairs({ "on_load", "on_draw", "on_input", "on_leave" }) do rawset(env, k, false) end
local loaded = {}
local function run(path) return assert(loadfile(APP .. "/" .. path, "t", env))() end
function env.require(name)
  if loaded[name] == nil then
    local v = run(name:gsub("%.", "/") .. ".lua")
    loaded[name] = v == nil and true or v
  end
  return loaded[name]
end

local function start()
  loaded, quit, invalid = {}, false, nil
  run("index.lua")
  env.on_load(ctx)
end

local function send(ev)
  ev.time_ms = clock
  local handled = env.on_input(ctx, ev)
  return handled
end

local DO = {}
function DO.start() start() end
local hold = false
function DO.hold(v) hold = v == "1" end
local function redraw()
  asked, out, commands, invalid = invalid, {}, 0, nil
  env.on_draw(ctx, g)
end
function DO.draw()
  redraw()
  io.write("[" .. table.concat(out, ",\n") .. "]\n")
end
function DO.tap(x, y)
  x, y, clock = math.tointeger(tonumber(x)), math.tointeger(tonumber(y)), clock + 400
  send({ type = "pointer", phase = "down", x = x, y = y })
  clock = clock + 60
  send({ type = "pointer", phase = "up", gesture = "tap", x = x, y = y, down_x = x, down_y = y })
end
function DO.swipe(dir)
  clock = clock + 400
  send({ type = "pointer", phase = "down", x = 240, y = 400 })
  send({ type = "pointer", phase = "move", x = 200, y = 400 })
  send({ type = "pointer", phase = "up", gesture = "swipe_" .. dir, x = 100, y = 400 })
end
-- A press is a press, a repeat and a release; the answer to Back's release counts.
function DO.key(k)
  clock = clock + 400
  send({ type = "key", phase = "down", key = k })
  clock = clock + 90
  if k ~= "back" then send({ type = "key", phase = "down", key = k }) end
  clock = clock + 30
  if send({ type = "key", phase = "up", key = k }) == false and k == "back" then quit = true end
end
function DO.leave() env.on_leave() end
function DO.seed(n) seed = math.tointeger(tonumber(n)) end
function DO.refuse(v) refuseWrites = v == "1" end
function DO.get(n) io.write(json(files[n] or ""), "\n") end
function DO.put(n, hex) files[n] = (hex or ""):gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end) end
function DO.file(n, hex) user[(n:gsub("%%20", " "))] = (hex or ""):gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end) end
function DO.files()
  local l = {}
  for n in pairs(user) do l[#l + 1] = n end
  table.sort(l)
  io.write(json(l), "\n")
end
function DO.type(hex)
  local fn = assert(typing, "nothing asked for a name")
  typing = nil
  fn(ctx, hex and hex:sub(2):gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end) or nil)
end
function DO.typing() io.write(typing and "1" or "0", "\n") end
function DO.state()
  collectgarbage() collectgarbage()
  io.write(json({ commands = commands, refresh = asked or "none", quit = quit,
    images = images, kb = math.ceil(collectgarbage("count")) }), "\n")
end

for line in io.lines() do
  local words = {}
  for w in line:gmatch("%S+") do words[#words + 1] = w end
  local what = table.remove(words, 1)
  local ok, err = pcall(DO[what], table.unpack(words))
  -- The reader redraws after each event that asked for it; `hold` keeps it from doing so.
  if ok and invalid and not hold and (what == "tap" or what == "key" or what == "swipe" or what == "start" or what == "type") then
    ok, err = pcall(redraw)
  end
  io.write(ok and "ok\n" or "error " .. tostring(err):gsub("\n", " ") .. "\n")
  io.flush()
end
