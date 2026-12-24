class_name StoryProgress
extends RefCounted
## Remembers which steps of the story the player has completed, and the day.

signal changed

const CLASS_STEP := &"class_passed"
const MATCH_STEP := &"match_played"
## These have to be completed again on the next day.
const DAILY_STEPS: Array[StringName] = [CLASS_STEP, MATCH_STEP]

var day := 1

var _completed: Dictionary[StringName, bool] = {}


func complete(step: StringName) -> void:
	_completed[step] = true
	changed.emit()


func is_complete(step: StringName) -> bool:
	return step in _completed


func start_next_day() -> void:
	day += 1
	for step in DAILY_STEPS:
		_completed.erase(step)
	changed.emit()
