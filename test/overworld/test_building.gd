extends MapTest
## Buildings of any size on a map.

const CELL := Vector2i(10, 12)

var _building: Building


func before_each() -> void:
	load_map("res://src/overworld/maps/test_map.tscn")
	# Only the building decides what is blocked.
	(map.get_node("Objects") as TileMapLayer).clear()
	_building = Building.new()
	_building.position = CELL * GridWalker.TILE_SIZE
	_building.texture = _image(48, 32)
	map.add_child(_building)


func test_blocks_exactly_the_cells_of_its_image() -> void:
	_assert_blocks(Rect2i(10, 11, 3, 2))


func test_another_image_stands_on_the_same_cell() -> void:
	assert_eq(_building.get_rect(), Rect2(0, -16, 48, 32))
	_building.texture = _image(32, 64)
	assert_eq(_building.get_rect(), Rect2(0, -48, 32, 64))
	_assert_blocks(Rect2i(10, 9, 2, 4))


func test_a_partly_covered_cell_blocks() -> void:
	_building.texture = _image(33, 40)
	_assert_blocks(Rect2i(10, 10, 3, 3))


func test_blocks_nothing_without_an_image() -> void:
	_building.texture = null
	assert_false(map.is_blocked(CELL))


func test_a_saved_offset_does_not_outlive_a_new_image() -> void:
	var building := Building.new()
	building.texture = _image(16, 48)
	building.offset = Vector2.ZERO
	add_child_autofree(building)
	assert_eq(building.offset, Vector2(0, -32))


func test_a_door_in_a_building_is_free() -> void:
	var door := Door.new()
	door.position = (CELL + Vector2i.RIGHT) * GridWalker.TILE_SIZE
	map.add_child(door)
	assert_false(map.is_blocked(CELL + Vector2i.RIGHT))
	assert_true(map.is_blocked(CELL))


func _image(width: int, height: int) -> Texture2D:
	return ImageTexture.create_from_image(
		Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	)


func _assert_blocks(cells: Rect2i) -> void:
	assert_eq(_building.cells(), cells)
	for x in range(cells.position.x - 1, cells.end.x + 1):
		for y in range(cells.position.y - 1, cells.end.y + 1):
			var cell := Vector2i(x, y)
			assert_eq(map.is_blocked(cell), cells.has_point(cell), str(cell))
