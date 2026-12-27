# In step with the KOReader plugin and CrossDeck

| | |
| --- | --- |
| **Rules copied from** crossdeck-koreader | `165a442ed1d5b7496285781d47c1036a2b8edaf8` (0.8.0) |
| **Screens follow** crossdeck | `5527dd51f8ebb62112a1df77187f29c395b0de3e` |

To update: pull both, `python3 -I tools/sync_rules.py ../crossdeck-koreader`, `python3 tools/gen_art.py
../crossdeck` and `python3 tools/gen_icons.py ../crossdeck-koreader`, port what changed in the plugin's screens by
hand (each file in `app/tools/` and `app/oracle/` names the one it follows), run the tests, change this table.

## Different on purpose

- The few lines in `PATCHES` in `tools/sync_rules.py`: Lua 5.5 writes 8 / 4 as 2.0, stops at a
  `table.remove` past the end, and the reader's numbers may be 32-bit.
- No white on black: the main key has a thick edge, a full clock keeps white lines between its slices.
- The X4 Pro's side buttons do the next thing: roll, draw, pass the turn, turn the page; on the X4 Classic the arrows move a ring and OK presses.
- The user's files are all in one folder, since an app has no folders in its own: a name starting with
  "prompts" is a deck, one starting with "tables" is for the Oracle, and any other shows in both.
- My tables reads about 160 KB at most, counting 160 bytes a line; files past that are named as left out.
- Major arcana in the strip of earlier draws have their number over a star, not their name: it does not fit.
- Questions before clearing or starting over are a box, not a second tap.
- Dice, and every other roll, come from the reader's own random source (`app/rng.lua`).
- Saves are this app's own, with a check number (`app/store.lua`); the dice log is CrossDeck's format.
