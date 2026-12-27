# Third-party content

The app's code is MIT (see LICENSE); the `app/mythic/` folder is not, and `app/core/engines.lua` is
CC BY-SA 4.0. The rules, tables and procedures come from CrossDeck (github.com/dreamwa11/crossdeck)
by way of its KOReader plugin (github.com/dreamwa11/crossdeck-koreader), and keep the licences they
have there. `tools/sync_rules.py` copies them and lists the few lines it changes.

**Oracle tables** (`app/core/oracle_tables.lua`) are from
*Ironsworn*, *Ironsworn: Delve* and *Ironsworn: Starforged* by Shawn Tomkin
(ironswornrpg.com), used under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), taken from the
Datasworn JSON (github.com/rsek/datasworn) by CrossDeck's
`tools_local/tabletop/gen_oracle.py` and copied here unchanged by
`tools/sync_rules.py`. Rows that point at other tables are dropped and
the text is folded to ASCII; the sentences around them are CrossDeck's, and so
are the mystery genre's tables (the `M*` tables).

**The One Page Solo Engine** v1.6 by Karl Hendricks (Inflatable Studios),
https://inflatablestudios.itch.io/one-page-solo-engine, licensed
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Its
procedures and tables are adapted in `app/core/engines.lua`
(lightly reworded to fit the screen), and that file is shared under the same
licence, CC BY-SA 4.0.

**Recluse** by Graven Utterance,
https://gravenutterance.com/2019/03/24/recluse-solo-engine/, licensed CC BY
4.0. Its dice procedure is implemented in `engines.lua`; when the dice are
equal, the hint for what the question got wrong comes from the One Page Solo
Engine's random event.

**Mythic Game Master Emulator Second Edition** by Tana Pigeon, Word Mill Games,
https://www.wordmillgames.com, licensed
[CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). Its Fate Chart,
Event Focus, Scene Adjustment and Meaning Tables are in
`app/mythic/`, made by crossdeck-koreader's
`tools/gen_mythic.py` from CrossDeck's `mythic.txt` and rearranged for a small screen. They are not covered by the MIT
license, and neither they nor the app and package that contain them may be
sold. Unofficial; not endorsed by Word Mill Games.

**Art** (`app/data/art_*.txt`, packed unchanged from CrossDeck's `TabletopArt.h` and `TabletopRws.h` by
`tools/gen_art.py`):

- **Tarot cards** (all 78, in two sizes): Pamela Colman Smith's drawings for the Rider-Waite-Smith deck
  (Rider, 1909), public domain (US: published 1909; UK/EU: Smith died 1951). From Steve P.'s restored scans
  of a 1909 Pam-A deck, via github.com/mixvlad/TarotCards, reduced to line art by CrossDeck.
- **Playing-card suits, tarot suits and the joker**: game-icons.net, by Lorc, Skoll and Delapouite,
  [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
- **App icon** (`app/icon.png`): a card and dice drawn for CrossDeck, with the spade from game-icons.net (Skoll,
  CC BY 3.0).
- **Card backs**: The Pale Motel's three backs (diamonds, chevrons, rays).

**Icons**: Map Crawl's marks (`app/mapicons.lua`) and the menu's icons for Hit Points, Prompts, Turns and Map
Crawl (`app/icons.lua`) are Lucide icons (lucide.dev), ISC, Copyright (c) 2026 Lucide Icons and Contributors,
turned into points by `tools/gen_icons.py`; the full licence is in `licenses/LUCIDE.txt`. The dice outlines
(`app/ui.lua`) were drawn for CrossDeck, and the menu's other pictures for this app.

**Clocks** follow the progress clocks of *Blades in the Dark* (John Harper)
and the progress tracks and progress move of *Ironsworn* (Shawn Tomkin, CC BY
4.0), as CrossDeck does; the rules are restated, nothing is copied.

**Prompts' example deck** and the **Map Crawl** tables are CrossDeck's own.

**Not in the app, but relied on**: what is known here of the reader's Lua host comes from
github.com/omer-faruq-xteink/touch-licorice-apps (MIT, Copyright (c) 2026 Omer Faruk Inel), and the test
stand-in in `tests/` works the way its offline harness does. No code of it is copied.
