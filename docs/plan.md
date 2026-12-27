# Plan

One free app, CrossDeck, with a menu and nine tools, for the X4 Pro (touch) and the X4 Classic
(buttons), working without Wi-Fi.

## One app or several?

One app. Measured in a 32-bit Lua 5.5 like the reader's:

| Rules and tables | Memory | While loading |
| --- | --- | --- |
| Dice | 17 KB | 30 KB |
| Clocks | 14 KB | 24 KB |
| Cards and Tarot | 11 KB | 20 KB |
| Hit Points, Turns, Prompts, Map Crawl | 32 KB | up to 26 KB each |
| Oracle (Ironsworn, OPSE, Recluse) | 177 KB | 385 KB |
| My tables | 27 KB, and your files | 48 KB |
| Mythic | 92 KB | 203 KB |
| **All nine at once** | **370 KB** | |

With the screens, every tool opened in one sitting and long files of the user's own, the app holds about 660 KB at
most. The tests run it in a hard limit of 1000 KB; with those same long files it still runs in 850 KB. The
community's notes say about 1 MB in October and 1.7 to 2 MB since. A tool is loaded only when it is opened,
and the tarot pictures (about 0.9 MB) stay on the card, one read at a time.

If a real reader turns out to have less, the Oracle's and Mythic's text moves to data files that are let go
when the Oracle closes, as CrossDeck's Dessen version does. That frees up to 270 KB.

One app also means one install, one listing, one set of credits, and one free app with Mythic in it.

## Order

1. **Done, offline:** all nine tools, for touch and for buttons, with their tests.
2. A package that can be copied to a card, for someone with a reader to try.
3. Studio, then the store.

## Needs Xteink's developer access

- The live preview in Studio: the real letters, the real memory limit, `require`.
- The official API pages, for the lines marked *check* in [platform.md](platform.md).
- Publishing. Before that: read the store's terms for free apps carrying CC BY-NC and CC BY-SA text.

After that, someone with a reader has to try it: no simulator shows ghosting, speed or button feel.
