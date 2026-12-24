extends MapTest
## The test map must be walkable, and every tile sheet is in use.

const MAPS_DIR := "res://src/overworld/maps/"
const SCENE := MAPS_DIR + "test_map.tscn"
const START := Vector2i(19, 15)
const ROOM := Vector2i(25, 10)


func before_each() -> void:
	load_map(SCENE)


func test_every_tile_sheet_is_used_on_a_map() -> void:
	var tiles: TileSet = (map.get_node("Ground") as TileMapLayer).tile_set
	var used := {}
	for file in DirAccess.get_files_at(MAPS_DIR):
		load_map(MAPS_DIR + file)
		for layer_name: String in ["Ground", "Objects"]:
			var layer: TileMapLayer = map.get_node(layer_name)
			assert_eq(layer.tile_set, tiles, file)
			for cell in layer.get_used_cells():
				used[layer.get_cell_source_id(cell)] = true
	for index in tiles.get_source_count():
		var source := tiles.get_source_id(index)
		assert_true(source in used, "tiles of sheet %d" % source)


func test_player_can_reach_the_room_but_not_the_edge() -> void:
	var player: Player = map.get_node("Player")
	assert_eq(player.position, Vector2(START * 16))
	var reached := reachable_cells(START)
	assert_has(reached, ROOM)
	assert_void_is_out_of_view(reached)


func test_everyone_can_be_reached_and_has_something_to_say() -> void:
	var kinds := assert_everyone_can_be_talked_to(START)
	assert_has(kinds, Npc)
	assert_has(kinds, Sign)
