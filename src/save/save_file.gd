class_name SaveFile
extends RefCounted
## Writes and reads the saved game. The save before the last one stays as a backup.

const DEFAULT_PATH := "user://save.json"

var _path: String


func _init(path := DEFAULT_PATH) -> void:
	_path = path


func exists() -> bool:
	return read() != null


## The last saved game, or the backup if it is broken, or null.
func read() -> SaveGame:
	for path: String in [_path, _backup_path()]:
		var data := _read_data(path)
		if data:
			return SaveGame.from_data(data)
	return null


## Returns false if the game could not be saved. The old save is still there then.
func write(save: SaveGame) -> bool:
	var new_path := _path + ".new"
	var file := FileAccess.open(new_path, FileAccess.WRITE)
	if file == null:
		return false
	var is_written := file.store_string(JSON.stringify(save.to_data(), "\t"))
	file.close()
	if not is_written or _read_data(new_path).is_empty():
		return false
	# A broken save must not replace a good backup.
	if _read_data(_path) and DirAccess.rename_absolute(_path, _backup_path()) != OK:
		return false
	return DirAccess.rename_absolute(new_path, _path) == OK


func _backup_path() -> String:
	return _path + ".backup"


## Empty if there is no file or it is broken.
func _read_data(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data
