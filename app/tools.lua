-- The tools, in the menu's order. Each is tools/<id>.lua, loaded when it is opened;
-- `blank` is the menu's line until it has been used.
return {
  { id = "cards", title = "Cards", blank = "52 of 52 left" },
  { id = "tarot", title = "Tarot", blank = "78 of 78 left" },
  { id = "dice", title = "Dice", blank = "Ready to roll" },
  { id = "oracle", title = "Oracle", blank = "Ask a question" },
  { id = "hp", title = "Hit Points", blank = "YOU 20" },
  { id = "clocks", title = "Clocks", blank = "None yet" },
  { id = "prompts", title = "Prompts", blank = "Your .txt decks" },
  { id = "turns", title = "Turns", blank = "No one yet" },
  { id = "map", title = "Map Crawl", blank = "A new dungeon" },
}
