extends SaveTest
## Saves of old versions must work forever. Read docs/SAVES.md when one of these tests fails.

const OLD_DIR := "res://test/save/old/"
const MAPS_DIR := "res://src/overworld/maps/"
## Players may have saved on these maps.
const RELEASED_MAPS: Array[String] = [
	"home_town",
	"player_room",
	"classroom",
	"chess_club",
	"pawnfield_shop",
	"route_1",
	"rookford",
	"rookford_arena",
	"route_2",
	"bishops_bay",
	"bishops_bay_arena",
	"bishops_bay_shop",
	"route_3",
	"knightholm",
	"knightholm_arena",
	"cave",
	"friend_house"
]


func test_there_is_a_save_for_every_version() -> void:
	for version in range(1, SaveGame.VERSION + 1):
		assert_true(FileAccess.file_exists(OLD_DIR + "v%d.json" % version), str(version))


func test_the_player_continues_at_the_same_place() -> void:
	var overworld := _continue(_read("v1.json"))
	var map := _map(overworld)
	assert_eq(map.scene_file_path, MAPS_DIR + "chess_club.tscn")
	assert_eq(map.player_cell(), Vector2i(5, 5))
	assert_eq(map.player_facing(), Vector2i.UP)
	assert_eq(map.progress.day, 7)
	assert_true((map.get_node("Scout") as Npc).visible, "the story goes on")
	assert_false((map.get_node("DialogueBox") as DialogueBox).visible)


func test_steps_of_old_saves_are_still_used() -> void:
	var sources := _all_sources("res://src/")
	for file in DirAccess.get_files_at(OLD_DIR):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OLD_DIR + file))
		assert_gt(data["progress"]["steps"].size(), 0)
		for step: String in data["progress"]["steps"]:
			assert_true('&"%s"' % step in sources, "%s of %s is gone" % [step, file])


func test_items_of_old_saves_still_exist() -> void:
	for file in DirAccess.get_files_at(OLD_DIR):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OLD_DIR + file))
		for id: String in data.get("inventory", {}).get("items", {}):
			assert_not_null(Item.find(id), "%s of %s is gone" % [id, file])


func test_version_1_gets_the_letter_only_after_the_win_against_vera() -> void:
	var inventory := _map(_continue(_read("v1.json"))).inventory
	assert_eq(inventory.count(&"scout_letter"), 1)
	assert_eq(inventory.money, 0)
	var early := SaveGame.from_data({"version": 1, "progress": {"steps": ["beat_pip"]}})
	assert_eq(early.inventory.count(&"scout_letter"), 0)


func test_version_2_keeps_its_coins_and_items() -> void:
	var inventory := _map(_continue(_read("v2.json"))).inventory
	assert_eq(inventory.money, 640)
	assert_eq(inventory.count(&"scout_letter"), 1)


func test_released_maps_still_exist() -> void:
	for map in RELEASED_MAPS:
		assert_true(ResourceLoader.exists(MAPS_DIR + map + ".tscn"), map)


func test_a_blocked_cell_leads_to_the_start_of_the_map() -> void:
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(999, -5), Vector2i(5, 7), Vector2i(5, 4)]:
		var save := _read("v1.json")
		save.cell = cell
		var map := _map(_continue(save))
		assert_eq(map.player_cell(), Vector2i(5, 6), str(cell))
		assert_true(map.progress.is_complete(&"beat_vera"))


func test_a_missing_map_leads_to_the_first_map() -> void:
	for name: String in ["", "map_of_another_version", "../maps/classroom"]:
		var save := _read("v1.json")
		save.map = name
		var overworld := _continue(save)
		assert_eq(_map(overworld).scene_file_path, overworld.first_map, name)
		assert_true(_map(overworld).progress.is_complete(&"beat_vera"))


func _read(file: String) -> SaveGame:
	return SaveFile.new(OLD_DIR + file).read()


func _continue(save: SaveGame) -> Overworld:
	var overworld: Overworld = load("res://src/overworld/overworld.tscn").instantiate()
	overworld.save_file = _file
	overworld.save = save
	add_child_autofree(overworld)
	return overworld


func _map(overworld: Overworld) -> OverworldMap:
	for child in overworld.get_children():
		if child is OverworldMap:
			return child
	return null


func _all_sources(folder: String) -> String:
	var text := ""
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "tscn", "tres"]:
			text += FileAccess.get_file_as_string(folder + file)
	for subfolder in DirAccess.get_directories_at(folder):
		text += _all_sources(folder + subfolder + "/")
	return text
