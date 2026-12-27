-- The user's own .txt files: decks for Prompts and tables for the Oracle. The reader gives
-- an app one folder on the card and no folders in it, so the start of a file's name says
-- which it is: "prompts Opening.txt", "tables Weather.txt". One that says neither is in both.

local UI = require("ui")

local Files = {}

local CHUNK = 65536

local function kindOf(name) return name:lower():match("^(prompt)s?[ _%-]") or name:lower():match("^(table)s?[ _%-]") end

--- The folder as the card shows it, "AppFiles/crossdeck".
function Files.folder()
  local path = ctx.files and ctx.files.path
  return type(path) == "string" and path:gsub("^/", "") or "AppFiles/crossdeck"
end

--- "Opening" for "prompts - Opening.txt".
function Files.shown(name)
  local s = name:gsub("%.[tT][xX][tT]$", "")
  if kindOf(name) then
    local rest = s:gsub("^%a+[ _%-]+", "")
    if rest ~= "" then s = rest end
  end
  return UI.clean(s)
end

local function names(kind)
  local out = {}
  local list = ctx.files and ctx.files:list()
  for _, f in ipairs(type(list) == "table" and list or {}) do
    local n = type(f) == "table" and f.name or f
    if type(n) == "string" and n:sub(1, 1) ~= "." and n:lower():match("%.txt$") then
      local k = kindOf(n)
      if k == nil or k == kind then out[#out + 1] = n end
    end
  end
  table.sort(out, function(a, b)
    local la, lb = Files.shown(a):lower(), Files.shown(b):lower()
    if la ~= lb then return la < lb end
    return a < b
  end)
  return out
end

--- The files of a kind ("prompt" or "table"), A to Z. When there is none the example is
-- written, so the format explains itself.
function Files.list(kind, exampleName, example)
  local list = names(kind)
  if #list == 0 and ctx.files and ctx.files:write(kind .. "s " .. exampleName, example) then list = names(kind) end
  return list
end

--- The first `most` bytes of a file, or nil when it cannot be read.
function Files.read(name, most)
  local parts, at = {}, 0
  while at < most do
    local s = ctx.files:read(name, at, math.min(CHUNK, most - at))
    if type(s) ~= "string" then
      if at == 0 then return nil end
      break
    end
    if s == "" then break end
    parts[#parts + 1], at = s, at + #s
  end
  return table.concat(parts)
end

return Files
