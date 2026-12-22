extends GutTest
## Loads every script, scene and resource of the game, so broken files fail the tests.

const SOURCE_DIR := "res://src"
const EXTENSIONS: Array[String] = ["gd", "tscn", "tres"]


func test_all_source_files_load() -> void:
	var broken: Array[String] = []
	for path in _find_files(SOURCE_DIR):
		var resource := load(path)
		if resource == null or (resource is GDScript and not _compiles(resource)):
			broken.append(path)
	assert_eq(broken, [] as Array[String], "files that do not load")


func _compiles(script: GDScript) -> bool:
	return script.can_instantiate() or script.is_abstract()


func _find_files(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	if not DirAccess.dir_exists_absolute(dir_path):
		return found
	for file in DirAccess.get_files_at(dir_path):
		if file.get_extension() in EXTENSIONS:
			found.append(dir_path.path_join(file))
	for sub_dir in DirAccess.get_directories_at(dir_path):
		found.append_array(_find_files(dir_path.path_join(sub_dir)))
	return found
