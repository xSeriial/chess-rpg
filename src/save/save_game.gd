class_name SaveGame
extends RefCounted
## Everything a saved game knows. Read docs/SAVES.md before you change it: saves of old versions
## must keep working.

## Goes up when old saves have to be converted in from_data().
const VERSION := 1

## The name of the map file without its folder. Empty if the save does not know it.
var map := ""
var cell := Vector2i.ZERO
var facing := Vector2i.DOWN
var progress := StoryProgress.new()


## Only strings, numbers, arrays and dictionaries, so that it can be written as JSON.
func to_data() -> Dictionary:
	return {
		"version": VERSION,
		"map": map,
		"cell": [cell.x, cell.y],
		"facing": [facing.x, facing.y],
		"progress": progress.to_data(),
	}


## Values that are missing or wrong keep their default.
static func from_data(data: Dictionary) -> SaveGame:
	var save := SaveGame.new()
	if data.get("map") is String:
		save.map = data["map"]
	save.cell = _read_vector(data.get("cell"), save.cell)
	var saved_facing := _read_vector(data.get("facing"), save.facing)
	if saved_facing in Player.SHEET_ROWS:
		save.facing = saved_facing
	if data.get("progress") is Dictionary:
		save.progress = StoryProgress.from_data(data["progress"])
	return save


static func _read_vector(value: Variant, default: Vector2i) -> Vector2i:
	if value is Array and value.size() == 2 and value.all(_is_number):
		return Vector2i(value[0], value[1])
	return default


static func _is_number(value: Variant) -> bool:
	return value is float or value is int
