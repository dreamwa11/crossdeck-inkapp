-- CrossDeck for Xteink's Licorice firmware: the tabletop tools of
-- github.com/dreamwa11/crossdeck as one InkApp with a menu.
--
-- This file only passes the host's callbacks on. nav.lua keeps the screens,
-- ui.lua draws them, tools.lua lists the tools, and a tool's own files are not
-- loaded until it is opened, which is what keeps memory low. The rules in core/
-- are copied from the KOReader plugin by tools/sync_rules.py.

local problem -- an error is shown instead of the host's "App error, closed"
local Nav

local function try(fn, ...)
  local ok, res = pcall(fn, ...)
  if ok then return res end
  problem = tostring(res)
  pcall(function() ctx:invalidate() end)
end

function on_load()
  try(function()
    Nav = require("nav")
    Nav.push(require("home").new())
  end)
end

function on_draw(_, g)
  if not problem then try(Nav.draw, g) end
  if problem then
    g:clear(0)
    g:text(16, 40, "Something went wrong. What you had is saved.", { font = ctx.fonts.small })
    for i = 0, 11 do
      local part = problem:sub(i * 44 + 1, i * 44 + 44)
      if part ~= "" then g:text(16, 80 + i * 24, part, { font = ctx.fonts.small }) end
    end
    g:text(16, 400, "Leave the app and open it again.", { font = ctx.fonts.small })
  end
end

-- The host leaves the app when this returns false for Back.
function on_input(_, ev)
  if problem or type(ev) ~= "table" then return false end
  return try(Nav.input, ev) ~= false
end

function on_leave() try(function() require("store").flush() end) end
