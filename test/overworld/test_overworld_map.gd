extends GutTest

const TILES: TileSet = preload("res://src/overworld/tiles.tres")
const THEME_DIR := "res://assets/tiles/"
const GRASS := Vector2i(0, 0)
const TREE := Vector2i(3, 0)

var _map: OverworldMap
var _ground: TileMapLayer
var _objects: TileMapLayer


func before_each() -> void:
	_map = OverworldMap.new()
	_ground = _add_layer()
	_objects = _add_layer()
	var player: Player = load("res://src/overworld/player.tscn").instantiate()
	player.name = "Player"
	player.position = Vector2(16, 0)
	_map.add_child(player)
	var box: DialogueBox = load("res://src/dialogue/dialogue_box.tscn").instantiate()
	box.name = "DialogueBox"
	_map.add_child(box)
	for x in 4:
		_ground.set_cell(Vector2i(x, 0), 0, GRASS)
	add_child_autofree(_map)


func after_each() -> void:
	Input.action_release(&"pad_right")


func test_ground_is_free() -> void:
	assert_false(_map.is_blocked(Vector2i(0, 0)))


func test_solid_tiles_block_on_every_layer() -> void:
	_objects.set_cell(Vector2i(0, 0), 0, TREE)
	_ground.set_cell(Vector2i(1, 0), 0, TREE)
	assert_true(_map.is_blocked(Vector2i(0, 0)))
	assert_true(_map.is_blocked(Vector2i(1, 0)))


func test_the_edge_of_the_map_blocks() -> void:
	assert_true(_map.is_blocked(Vector2i(-1, 0)))
	assert_true(_map.is_blocked(Vector2i(4, 0)))


func test_a_locked_door_blocks_until_its_step_is_complete() -> void:
	var door := Door.new()
	door.position = Vector2(48, 0)
	door.open_step = &"key"
	door.locked_dialogue = Dialogue.new()
	door.locked_dialogue.pages = ["Locked."]
	_map.add_child(door)
	var player: Player = _map.get_node("Player")
	var box: DialogueBox = _map.get_node("DialogueBox")
	assert_true(_map.is_blocked(door.cell()))
	player.interacted.emit(door.cell(), Vector2i.RIGHT)
	assert_true(box.visible)
	box.hide()
	_map.progress.complete(&"key")
	assert_false(_map.is_blocked(door.cell()))
	player.interacted.emit(door.cell(), Vector2i.RIGHT)
	assert_false(box.visible)


func test_player_starts_at_the_placed_position_and_stops_at_solid_tiles() -> void:
	var player: Player = _map.get_node("Player")
	assert_eq(player.position, Vector2(16, 0))
	_objects.set_cell(Vector2i(3, 0), 0, TREE)
	Input.action_press(&"pad_right")
	simulate(player, 100, 0.0)
	assert_eq(player.position, Vector2(32, 0))


func test_every_theme_sheet_is_in_the_tile_set() -> void:
	var sheets: Array[String] = []
	for index in TILES.get_source_count():
		var source: TileSetAtlasSource = TILES.get_source(TILES.get_source_id(index))
		sheets.append(source.texture.resource_path)
		assert_eq(source.texture_region_size, Vector2i(16, 16))
		var size := source.get_atlas_grid_size()
		var frames := 0
		for tile in source.get_tiles_count():
			frames += source.get_tile_animation_frames_count(source.get_tile_id(tile))
		assert_eq(frames, size.x * size.y, "tiles and animation frames of " + sheets[-1])
	for file in DirAccess.get_files_at(THEME_DIR):
		if file.get_extension() == "png":
			assert_has(sheets, THEME_DIR + file)


func _add_layer() -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.tile_set = TILES
	_map.add_child(layer)
	return layer
