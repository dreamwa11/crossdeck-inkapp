# CrossDeck for Xteink readers

Tabletop tools for solo roleplaying, from [CrossDeck](https://github.com/dreamwa11/crossdeck), as an
InkApp for Xteink's own Licorice firmware (X4 Pro and X4 Classic).

**Status: early.** All nine tools work in a simulator. Nothing has been tried on a real reader, and there is nothing
to install yet. The plan is in [docs/plan.md](docs/plan.md).

![Cards, Tarot, Hit Points and more](docs/screens/tools.png)
![Dice](docs/screens/dice.png)
![Clocks and tracks](docs/screens/clocks.png)
![The Oracle, Mythic and My tables](docs/screens/oracle.png)

## Your own prompts and tables

Plain .txt files in `AppFiles/crossdeck` on the card (Prompts and the list of oracles show the folder's exact name).
Start a file's name with `prompts` for a deck, `tables` for roll tables. The first visit to each writes an example.
The formats are [the KOReader plugin's](https://github.com/dreamwa11/crossdeck-koreader#your-own-roll-tables).

## Credits and licences

The code is MIT. The game text keeps its own licences: Ironsworn by Shawn Tomkin (CC BY 4.0), the One Page Solo
Engine by Karl Hendricks (CC BY-SA 4.0), Recluse by Graven Utterance (CC BY 4.0) and Mythic Game Master Emulator
Second Edition by Tana Pigeon, [Word Mill Games](https://www.wordmillgames.com) (CC BY-NC 4.0).

**Mythic is not MIT.** Its text is in `app/mythic/` with its own licence. Neither it nor an app that contains it may
be sold. This app is free and unofficial, and is not made or endorsed by Word Mill Games or Xteink.

The tarot is Pamela Colman Smith's (public domain); suits and the joker are from game-icons.net (CC BY 3.0); icons are
from Lucide (ISC). Everything is listed in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
