# CrossDeck for Xteink's Licorice firmware

A Lua InkApp with CrossDeck's tabletop tools. The owner is not a programmer and has no reader:
explain in plain words, and show screenshots.

- Ask before every push. No Claude attribution in commits.
- crossdeck and crossdeck-koreader are only read here. Never change them.
- Tools only, no games. The app must stay free (Mythic is CC BY-NC).
- `app/core/` and `app/mythic/` are copies: change them only through `tools/sync_rules.py`.
- Keep the credits right: `app/credits.lua`, `THIRD-PARTY-NOTICES.md`, `app/mythic/LICENSE.md`.
- Pictures come from `tools/gen_art.py` and `tools/gen_icons.py`; never edit `app/data/` by hand.
- Saves from older versions must keep working.
- What the reader allows is in `docs/platform.md`; the plan is in `docs/plan.md`.

## Tests

    tools/get_lua.sh                                          once: builds Lua 5.5, 64- and 32-bit
    python3 tests/test_app.py                                 the app, in the simulator
    python3 tools/build.py                                    joins the files for the reader: build/crossdeck
    APP=build/crossdeck python3 tests/test_app.py             the joined app, before every release
    tests/check_rules.sh ../crossdeck-koreader ../crossdeck   the rules, against CrossDeck's C++
    .lua/lua32 tests/memory.lua app                           memory for each tool
    python3 tests/shots.py                                    pictures into docs/screens
