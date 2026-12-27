-- What is kept between launches, a small text file for each tool in the app's own
-- folder on the card. A tool saves a table after every change; it is written then
-- and there, so nothing is lost if the battery goes.
--
-- The text is this app's own: "i12" and "s5:hello" for numbers and words, "t" and
-- "f", and "{" key value .. "}" for tables, after "cd1" and a check number. It is read by
-- the few lines below and never run. A file cut short or damaged does not match its
-- number and reads as nil: that tool then starts afresh, and the others are untouched.

local Store = {}

local function put(out, v)
  local t = type(v)
  if t == "number" then
    out[#out + 1] = "i" .. string.format("%d", math.tointeger(v) or 0) .. " "
  elseif t == "string" then
    out[#out + 1] = "s" .. #v .. ":" .. v
  elseif t == "boolean" then
    out[#out + 1] = v and "t" or "f"
  elseif t == "table" then
    out[#out + 1] = "{"
    for k, x in pairs(v) do
      put(out, k)
      put(out, x)
    end
    out[#out + 1] = "}"
  else
    error("cannot save a " .. t)
  end
end

-- Kept below 2^31 all the way: the reader's numbers may stop there.
local function check(s)
  local h = 7
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 16777213 end
  return h
end

function Store.encode(v)
  local out = {}
  put(out, v)
  local s = table.concat(out)
  return "cd1 " .. check(s) .. " " .. s
end

local function get(s, at, deep)
  local c = s:sub(at, at)
  if c == "i" then
    local d, after = s:match("^(%-?%d+) ()", at + 1)
    if not d or #d > 11 then error("number") end
    return math.tointeger(tonumber(d)) or error("number"), after
  elseif c == "s" then
    local n, from = s:match("^(%d+):()", at + 1)
    n = n and #n < 7 and tonumber(n) or error("words")
    if from + n - 1 > #s then error("cut") end
    return s:sub(from, from + n - 1), from + n
  elseif c == "t" or c == "f" then
    return c == "t", at + 1
  elseif c == "{" and deep < 12 then
    local t = {}
    at = at + 1
    while s:sub(at, at) ~= "}" do
      local k, v
      k, at = get(s, at, deep + 1)
      v, at = get(s, at, deep + 1)
      t[k] = v
    end
    return t, at + 1
  end
  error("damaged")
end

--- The value, or nil when the text is not one.
function Store.decode(s)
  local sum, at = (type(s) == "string" and s or ""):match("^cd1 (%d+) ()")
  if not sum then return nil end
  s = s:sub(at)
  if sum ~= tostring(check(s)) then return nil end
  local ok, v, after = pcall(get, s, 1, 0)
  if ok and after == #s + 1 then return v end
end

-- ---- the files -------------------------------------------------------------------

local written, waiting = {}, {}

function Store.readText(name)
  local s = ctx.storage:read(name .. ".txt")
  if type(s) ~= "string" then return nil end
  written[name] = s
  return s
end

function Store.read(name) return Store.decode(Store.readText(name)) end

--- Writes it if it changed. What the card refuses is tried again on leaving.
function Store.writeText(name, s)
  if written[name] == s then return end
  if ctx.storage:write(name .. ".txt", s) then
    written[name], waiting[name] = s, nil
  else
    waiting[name] = s
  end
end

function Store.write(name, v) Store.writeText(name, Store.encode(v)) end

function Store.flush()
  for name, s in pairs(waiting) do
    if ctx.storage:write(name .. ".txt", s) then written[name] = s end
  end
  waiting = {}
end

-- ---- the menu's lines ------------------------------------------------------------

-- Each tool leaves a line on where it stands, so the menu can show all of them
-- without loading any.
local lines

function Store.status(id)
  if not lines then
    lines = Store.read("menu")
    if type(lines) ~= "table" then lines = {} end
  end
  return type(lines[id]) == "string" and lines[id] or nil
end

function Store.setStatus(id, s)
  if Store.status(id) == s then return end
  lines[id] = s
  Store.write("menu", lines)
end

return Store
