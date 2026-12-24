class_name StoryProgress
extends RefCounted
## Remembers which steps of the story the player has completed.

var _completed: Dictionary[StringName, bool] = {}


func complete(step: StringName) -> void:
	_completed[step] = true


func is_complete(step: StringName) -> bool:
	return step in _completed
