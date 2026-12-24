# Saved games

A saved game must work in every later version of the game. The player continues at the same place in the story, even when the maps and the story have grown.

## What is stored
`user://save.json` holds the version of the format, the map, the cell, the direction, the day, the completed steps of the story, the coins, the items and the cosmetics in use. See `src/save/save_game.gd`.

## Rules
- **Never rename or reuse** a step of the story, such as `beat_pip`, the file of a map, or the file of an item in `src/items/`. Saves know them by name.
- **New values** need a default that fits an old save. `from_data()` must never fail when a value is missing.
- **New story parts** may not lock out players who are already further. Ask for the step they have completed, not for a new one they cannot get any more.
- **Changed maps** are fine. If the saved cell is blocked, the player starts at the place of the `Player` node. If the map is gone, the game continues on the first map.
- **If a name or the format has to change**, raise `VERSION` and convert the old data at the start of `from_data()`. An older version of the game never overwrites a newer save.

## Test files
`test/save/old/` holds one save for each version of the format. Never change these files. Add a new one with every new version. The tests load all of them and check that their steps, maps and items still exist.
