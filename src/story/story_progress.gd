class_name StoryProgress
extends RefCounted
## Remembers which steps of the story the player has completed, and the day.

signal changed

const CLASS_STEP := &"class_passed"
const MATCH_STEP := &"match_played"
## Steps with the name of a map remember that the player has been there.
const VISITED := "visited_"
## These have to be completed again on the next day.
const DAILY_STEPS: Array[StringName] = [CLASS_STEP, MATCH_STEP]

var day := 1

var _completed: Dictionary[StringName, bool] = {}


func complete(step: StringName) -> void:
	_completed[step] = true
	changed.emit()


func is_complete(step: StringName) -> bool:
	return step in _completed


## map is the name of the map file without its folder.
func visit(map: String) -> void:
	if not has_visited(map):
		complete(VISITED + map)


func has_visited(map: String) -> bool:
	return is_complete(VISITED + map)


func start_next_day() -> void:
	day += 1
	for step in DAILY_STEPS:
		_completed.erase(step)
	changed.emit()


func to_data() -> Dictionary:
	return {
		"day": day, "steps": _completed.keys().map(func(step: StringName) -> String: return step)
	}


## Steps this version does not know are kept.
static func from_data(data: Dictionary) -> StoryProgress:
	var progress := StoryProgress.new()
	var saved_day: Variant = data.get("day")
	if saved_day is float or saved_day is int:
		progress.day = maxi(1, saved_day)
	var steps: Variant = data.get("steps")
	if steps is Array:
		for step: Variant in steps:
			if step is String:
				progress.complete(step)
	return progress
