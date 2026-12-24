extends GutTest
## Walking through doors, and the links between all maps.

const MAPS_DIR := "res://src/overworld/maps/"
const HOUSE_DOOR := Vector2i(11, 13)
const HOUSE_EXIT := Vector2i(4, 7)

var _overworld: Overworld
var _fade: Fade
var _black: ColorRect


func before_each() -> void:
	_overworld = load("res://src/overworld/overworld.tscn").instantiate()
	_overworld.first_map = MAPS_DIR + "test_map.tscn"
	add_child_autofree(_overworld)
	_fade = _overworld.get_node("Fade")
	_black = _fade.get_node("Black")


func after_each() -> void:
	for action in Player.DIRECTIONS:
		Input.action_release(action)


func test_starts_on_the_first_map_without_a_fade() -> void:
	assert_eq(_map().scene_file_path, _overworld.first_map)
	assert_eq(_black.color.a, 0.0)


func test_fades_to_black_before_the_map_changes() -> void:
	var outside := _map()
	_enter_house()
	assert_eq(_map(), outside)
	assert_eq(_player().position, Vector2(HOUSE_DOOR * 16), "stands in the door")
	simulate(_fade, Fade.STEPS / 2, 0.0)
	assert_eq(_black.color.a, 0.5)
	assert_eq(_map(), outside)
	simulate(_fade, Fade.STEPS / 2, 0.0)
	assert_eq(_black.color.a, 1.0)
	assert_eq(_map().scene_file_path, MAPS_DIR + "test_house.tscn")
	simulate(_fade, Fade.STEPS, 0.0)
	assert_eq(_black.color.a, 0.0)


func test_walks_into_the_house_and_out_again() -> void:
	_enter_house()
	simulate(_fade, Fade.STEPS * 2, 0.0)
	assert_eq(_player().position, Vector2((HOUSE_EXIT + Vector2i.UP) * 16))
	assert_eq(_facing(), Vector2i.UP)
	_walk(&"pad_down", GridWalker.TURN_TICKS + 1 + 16)
	simulate(_fade, Fade.STEPS * 2, 0.0)
	assert_eq(_map().scene_file_path, MAPS_DIR + "test_map.tscn")
	assert_eq(_player().position, Vector2((HOUSE_DOOR + Vector2i.DOWN) * 16))
	assert_eq(_facing(), Vector2i.DOWN)


func test_player_is_frozen_until_the_fade_is_over() -> void:
	_enter_house()
	assert_false(_map().can_process())
	simulate(_fade, Fade.STEPS * 2 - 1, 0.0)
	assert_false(_map().can_process())
	assert_false(_player().can_process())
	simulate(_fade, 1, 0.0)
	assert_true(_player().can_process())


func test_camera_shows_the_new_map() -> void:
	_enter_house()
	simulate(_fade, Fade.STEPS * 2, 0.0)
	assert_true((_player().get_node("Camera") as Camera2D).is_current())


func test_every_door_leads_to_a_door_with_a_free_cell_in_front() -> void:
	var count := 0
	for file in DirAccess.get_files_at(MAPS_DIR):
		if file.get_extension() != "tscn":
			continue
		var map := _load_map(MAPS_DIR + file)
		for door in _doors(map):
			count += 1
			var label := "%s in %s" % [door.name, file]
			assert_eq(door.get_parent(), map, label + " is directly under the map")
			assert_true(ResourceLoader.exists(door.target_map), label)
			var target_map := _load_map(door.target_map)
			var target := target_map.get_node_or_null(NodePath(door.target_door)) as Door
			assert_not_null(target, label)
			if target:
				# Whoever comes from behind a gate has opened it.
				for child in target_map.get_children():
					if child is Gate:
						target_map.progress.complete((child as Gate).open_step)
				var front := target.cell() + target.exit_direction()
				assert_false(target_map.is_blocked(front), label)
				target_map.progress.complete(target.open_step)
				assert_false(target_map.is_blocked(target.cell()), label)
	assert_gt(count, 0)


func _load_map(path: String) -> OverworldMap:
	var map: OverworldMap = load(path).instantiate()
	add_child_autofree(map)
	return map


func _doors(map: OverworldMap) -> Array[Door]:
	var doors: Array[Door] = []
	doors.assign(
		map.find_children("*", "Marker2D", true, false).filter(
			func(n: Node) -> bool: return n is Door
		)
	)
	return doors


func _enter_house() -> void:
	_player().enter(HOUSE_DOOR + Vector2i.DOWN, _map().is_blocked, Vector2i.UP)
	_walk(&"pad_up", 16)


func _walk(action: StringName, ticks: int) -> void:
	Input.action_press(action)
	simulate(_player(), ticks, 0.0)
	Input.action_release(action)


func _map() -> OverworldMap:
	for child in _overworld.get_children():
		if child is OverworldMap:
			return child
	return null


func _player() -> Player:
	return _map().get_node("Player")


func _facing() -> Vector2i:
	return Player.SHEET_ROWS[(_player().get_node("Sprite") as Sprite2D).frame_coords.y]
