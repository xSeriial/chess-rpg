@abstract class_name SaveTest
extends GutTest
## Helpers for tests with a save file of their own. The real saved game is never touched.

const PATH := "user://test_save.json"

var _file: SaveFile


func before_each() -> void:
	_delete_files()
	_file = SaveFile.new(PATH)


func after_each() -> void:
	_delete_files()


func _delete_files() -> void:
	for ending: String in ["", ".new", ".backup"]:
		if FileAccess.file_exists(PATH + ending):
			DirAccess.remove_absolute(PATH + ending)


func _save(map: String, day := 1) -> SaveGame:
	var save := SaveGame.new()
	save.map = map
	save.progress.day = day
	return save


func _store(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
