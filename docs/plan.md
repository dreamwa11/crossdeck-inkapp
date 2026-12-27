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

The menu, Dice and Clocks with their screens take under 140 KB in the tests. A tool is not loaded until
it is opened, so nobody pays for what they do not use. If the Oracle's 385 KB proves tight on a reader, its
text moves to a data file read a row at a time, as CrossDeck's Dessen version does.

One app also means one install, one listing, one set of credits, and one free app with Mythic in it.
The tarot pictures (about 0.8 MB) stay on the card, one read at a time.

## Order

1. **Done, offline:** all the rules and tables; the menu, Dice and Clocks; tests.
2. You look at the screens and say what to change.
3. Hit Points, Turns, Cards, Prompts, Map Crawl.
4. Oracle, then Mythic and My tables in it.
5. Tarot, last: its pictures are the biggest unknown.

## Needs Xteink's developer access

- The live preview in Studio: the real letters, the real memory limit, `require`.
- The official API pages, for the lines marked *check* in [platform.md](platform.md).
- Publishing. Before that: read the store's terms for free apps carrying CC BY-NC and CC BY-SA text.

After that, someone with a reader has to try it: no simulator shows ghosting, speed or button feel.
