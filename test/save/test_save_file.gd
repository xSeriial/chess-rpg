extends SaveTest


func test_keeps_everything() -> void:
	var save := _save("classroom", 4)
	save.cell = Vector2i(3, 5)
	save.facing = Vector2i.LEFT
	save.progress.complete(&"beat_pip")
	assert_false(_file.exists())
	assert_true(_file.write(save))
	assert_true(_file.exists())
	var read := _file.read()
	assert_eq(read.map, "classroom")
	assert_eq(read.cell, Vector2i(3, 5))
	assert_eq(read.facing, Vector2i.LEFT)
	assert_eq(read.progress.day, 4)
	assert_true(read.progress.is_complete(&"beat_pip"))
	assert_false(read.progress.is_complete(&"beat_vera"))


func test_a_broken_file_falls_back_to_the_save_before() -> void:
	_file.write(_save("home_town", 1))
	_file.write(_save("home_town", 2))
	assert_eq(_file.read().progress.day, 2)
	_store(PATH, '{"version": 1, "map": "ho')
	assert_eq(_file.read().progress.day, 1)
	# The broken file must not replace the good backup.
	_file.write(_save("home_town", 3))
	_store(PATH, "")
	assert_eq(_file.read().progress.day, 1)


func test_a_crash_while_saving_keeps_the_last_save() -> void:
	_file.write(_save("home_town", 1))
	_store(PATH + ".new", "{")
	assert_eq(_file.read().progress.day, 1)
	DirAccess.rename_absolute(PATH, PATH + ".backup")
	assert_eq(_file.read().progress.day, 1, "between the two renames")


func test_files_without_a_save_do_not_count() -> void:
	for text: String in ["", "nonsense", "[]", "{}", "null", "12"]:
		_store(PATH, text)
		assert_false(_file.exists(), text)


func test_says_when_saving_fails() -> void:
	assert_false(SaveFile.new("user://no_such_folder/save.json").write(_save("home_town")))


func test_fails_when_the_browser_does_not_keep_files() -> void:
	assert_true(_file.is_persistent)
	_file.is_persistent = false
	assert_false(_file.write(_save("home_town")))
	assert_false(_file.exists())


func test_does_not_replace_a_save_of_a_newer_version() -> void:
	var text := '{"version": %d, "map": "home_town", "new": 1}' % (SaveGame.VERSION + 1)
	_store(PATH, text)
	assert_eq(_file.read().map, "home_town")
	assert_false(_file.write(_save("classroom")))
	assert_eq(FileAccess.get_file_as_string(PATH), text)


func test_missing_or_wrong_values_get_defaults() -> void:
	for data: Dictionary in [
		{"version": 1},
		{"map": 5, "cell": "here", "facing": [7, 7], "progress": []},
		{"cell": [1], "facing": null, "progress": {"day": "x", "steps": 3}},
		{"cell": ["a", "b"], "progress": {"day": -4, "steps": [1, null]}},
	]:
		var save := SaveGame.from_data(data)
		assert_eq(save.map, "")
		assert_eq(save.cell, Vector2i.ZERO)
		assert_eq(save.facing, Vector2i.DOWN)
		assert_eq(save.progress.day, 1)


func test_unknown_steps_are_kept() -> void:
	var save := SaveGame.from_data({"progress": {"steps": ["from_another_version"]}})
	_file.write(save)
	assert_true(_file.read().progress.is_complete(&"from_another_version"))
