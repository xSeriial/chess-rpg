extends MapTest
## The test map shows both tile sheets and must be walkable.

const SCENE := "res://src/overworld/maps/test_map.tscn"
const START := Vector2i(19, 15)
const ROOM := Vector2i(25, 10)


func before_each() -> void:
	load_map(SCENE)


func test_uses_every_tile_sheet() -> void:
	var ground: TileMapLayer = map.get_node("Ground")
	var objects: TileMapLayer = map.get_node("Objects")
	for index in ground.tile_set.get_source_count():
		var source := ground.tile_set.get_source_id(index)
		var cells := ground.get_used_cells_by_id(source) + objects.get_used_cells_by_id(source)
		assert_gt(cells.size(), 0, "tiles of sheet %d" % source)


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
