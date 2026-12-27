-- The tools, in the menu's order. `file` is loaded when the tool is opened; one
-- without a file is not made yet and does not show.
return {
  { id = "cards", title = "Cards", blank = "52 of 52 left" },
  { id = "tarot", title = "Tarot", blank = "78 of 78 left" },
  { id = "dice", title = "Dice", blank = "Ready to roll", file = "tools.dice" },
  { id = "oracle", title = "Oracle", blank = "Ask a question" },
  { id = "hp", title = "Hit Points", blank = "YOU 20" },
  { id = "clocks", title = "Clocks", blank = "None yet", file = "tools.clocks" },
  { id = "prompts", title = "Prompts", blank = "Your decks" },
  { id = "turns", title = "Turns", blank = "Nobody yet" },
  { id = "map", title = "Map Crawl", blank = "A new dungeon" },
}
