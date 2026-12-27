# What the reader allows

Read on 27 December 2026 from the notes and published apps of
[touch-licorice-apps](https://github.com/omer-faruq-xteink/touch-licorice-apps), which probed a real
X4 Pro. Xteink's own API documentation is for approved developers and has not been seen yet: check
every line marked **check** against it when access comes.

| | |
| --- | --- |
| Screen | 480x800, black and white, no grey |
| Lua | 5.5; numbers most likely 32-bit; no `io`, `os`, `load`, `print` or `collectgarbage` |
| Memory | noted as about 1 MB in October, 1.7 to 2 MB on later firmware (**check**) |
| Drawing | about 1024 commands a screen, the rest silently dropped; about 60 points a shape |
| Text | black only, so no white words on black; three system sizes, larger ones may not exist |
| Black areas | large ones leave ghosts |
| Package | at most 32 code files, 512 KB together; text files of at most 1 MB each. `tools/build.py` sees to it |
| Time | about 1 s for a touch, 1.5 s for a redraw; a redraw takes about half a second |
| Pictures | 1-bit PNGs, 8 held at once; turning one upside down is optional (**check** in Studio) |
| Files | private ones by name; the user's in `AppFiles/<app>`, with no folders in it; `require` loads the package's own Lua files (**check** in Studio) |
| Input | X4 Pro: touch, two side buttons, Home. X4 Classic: buttons only (**check** the key names, and that `ctx.input.pointer` is unset there) |

`tests/host.lua` holds the app to these.
