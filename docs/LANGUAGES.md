# Languages

The game is in English, German and Spanish. The player chooses on the title screen. Without a choice it uses the language of the device, or English.

## How it works
- All texts in scenes, resources and code are in English. The English text is the key of its translation in `src/language/<code>.po`.
- Text boxes, lists and labels translate by themselves. Code that builds a text from parts calls `tr()` for each part.
- The choice is stored in `user://settings.cfg`, not in the saved game.

## Change or add a text
1. Write it in English where it belongs.
2. Add it to every `.po` file. The tests name each text that is missing, too long or no longer in the game.
3. Keep values such as `{item}` as they are. They can stand in another place of the sentence.

## Add a language
1. Copy a `.po` file, name it after the language code and translate it.
2. Add it to `NAMES` in `src/language/game_language.gd`, and to `locale/translations` in `project.godot`.
