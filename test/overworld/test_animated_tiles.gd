extends GutTest
## Water and wind grass from the shared tile set.

const TILES: TileSet = preload("res://src/overworld/tiles.tres")
const WATER := 2
const WIND_GRASS := 3
const FRAMES := 4

var _layer: TileMapLayer


func before_each() -> void:
	_layer = TileMapLayer.new()
	_layer.tile_set = TILES
	add_child_autofree(_layer)


func test_every_tile_has_four_frames() -> void:
	for id: int in [WATER, WIND_GRASS]:
		var source: TileSetAtlasSource = TILES.get_source(id)
		for index in source.get_tiles_count():
			var tile := source.get_tile_id(index)
			assert_eq(source.get_tile_animation_frames_count(tile), FRAMES, "%d %s" % [id, tile])
			assert_gt(source.get_tile_animation_speed(tile), 0.0)


func test_water_blocks_and_wind_grass_does_not() -> void:
	var water: TileSetAtlasSource = TILES.get_source(WATER)
	for index in water.get_tiles_count():
		var tile := water.get_tile_id(index)
		assert_true(water.get_tile_data(tile, 0).get_custom_data(OverworldMap.SOLID), str(tile))
	var grass: TileSetAtlasSource = TILES.get_source(WIND_GRASS)
	assert_false(grass.get_tile_data(Vector2i.ZERO, 0).get_custom_data(OverworldMap.SOLID))


func test_a_lake_gets_shores_on_all_sides() -> void:
	_paint(["###", "###", "###"])
	for x in 3:
		for y in 3:
			assert_eq(_layer.get_cell_atlas_coords(Vector2i(x, y)), Vector2i(x, y))


func test_narrow_water_gets_shores_on_both_sides() -> void:
	_paint(["###"])
	for x in 3:
		assert_eq(_layer.get_cell_atlas_coords(Vector2i(x, 0)), Vector2i(x, 3))
	_layer.clear()
	_paint(["#", "#", "#"])
	for y in 3:
		assert_eq(_layer.get_cell_atlas_coords(Vector2i(0, y)), Vector2i(3, y))
	_layer.clear()
	_paint(["#"])
	assert_eq(_layer.get_cell_atlas_coords(Vector2i.ZERO), Vector2i(3, 3))


func test_land_that_reaches_into_a_lake_gets_inner_corners() -> void:
	_paint(["..##..", "..##..", "######", "######", "..##..", "..##.."])
	assert_eq(_layer.get_cell_atlas_coords(Vector2i(2, 2)), Vector2i(0, 4))
	assert_eq(_layer.get_cell_atlas_coords(Vector2i(3, 2)), Vector2i(1, 4))
	assert_eq(_layer.get_cell_atlas_coords(Vector2i(2, 3)), Vector2i(2, 4))
	assert_eq(_layer.get_cell_atlas_coords(Vector2i(3, 3)), Vector2i(3, 4))


func test_painting_more_water_updates_the_shore() -> void:
	_paint(["##", "##"])
	_paint(["####", "####"])
	assert_eq(_layer.get_cell_atlas_coords(Vector2i(1, 0)), Vector2i(1, 0))
	assert_eq(_layer.get_cell_atlas_coords(Vector2i(3, 0)), Vector2i(2, 0))


## Paints every # like the terrain tool of the editor.
func _paint(rows: Array[String]) -> void:
	var cells: Array[Vector2i] = []
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				cells.append(Vector2i(x, y))
	_layer.set_cells_terrain_connect(cells, 0, 0)
