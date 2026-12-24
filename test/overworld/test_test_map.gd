extends GutTest
## The test map shows both tile sheets and must be walkable.

const SCENE := "res://src/overworld/maps/test_map.tscn"
const START := Vector2i(19, 15)
const ROOM := Vector2i(25, 10)

var _map: OverworldMap


func before_each() -> void:
	_map = load(SCENE).instantiate()
	add_child_autofree(_map)


func test_uses_every_tile_sheet() -> void:
	var ground: TileMapLayer = _map.get_node("Ground")
	var objects: TileMapLayer = _map.get_node("Objects")
	for index in ground.tile_set.get_source_count():
		var source := ground.tile_set.get_source_id(index)
		var cells := ground.get_used_cells_by_id(source) + objects.get_used_cells_by_id(source)
		assert_gt(cells.size(), 0, "tiles of sheet %d" % source)


func test_player_can_reach_the_room_but_not_the_edge() -> void:
	var player: Player = _map.get_node("Player")
	assert_eq(player.position, Vector2(START * 16))
	var reached := _reachable_cells(START)
	assert_has(reached, ROOM)
	var edge: Rect2i = _map.get_node("Ground").get_used_rect()
	# Half a screen of border keeps the void out of view.
	var inside := edge.grow_individual(-7, -5, -7, -5)
	assert_true(reached.keys().all(func(cell: Vector2i) -> bool: return inside.has_point(cell)))


func test_everyone_can_be_reached_and_has_something_to_say() -> void:
	var reached := _reachable_cells(START)
	var kinds: Array[Script] = []
	for child in _map.get_children():
		var interactable := child as Interactable
		if interactable == null:
			continue
		kinds.append(interactable.get_script())
		var cell := interactable.cell()
		assert_true(
			Player.SHEET_ROWS.any(func(side: Vector2i) -> bool: return cell + side in reached),
			"way to " + interactable.name
		)
		assert_false(interactable.interact(Vector2i.UP).pages.is_empty(), interactable.name)
	assert_has(kinds, Npc)
	assert_has(kinds, Sign)


func _reachable_cells(start: Vector2i) -> Dictionary[Vector2i, bool]:
	var reached: Dictionary[Vector2i, bool] = {start: true}
	var open: Array[Vector2i] = [start]
	while open:
		var cell: Vector2i = open.pop_back()
		for direction in Player.SHEET_ROWS:
			var next := cell + direction
			if next not in reached and not _map.is_blocked(next):
				reached[next] = true
				open.append(next)
	return reached
