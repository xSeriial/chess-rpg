extends GutTest
## The world map, from the present of the teacher to the marker, with real button presses.

const MAPS_DIR := "res://src/overworld/maps/"
const MAP := &"world_map"

var _overworld: Overworld
var _world_map: WorldMap


func before_each() -> void:
	_overworld = load("res://src/overworld/overworld.tscn").instantiate()
	_overworld.first_map = MAPS_DIR + "route_1.tscn"
	add_child_autofree(_overworld)
	_world_map = _overworld.get_node("WorldMap")


func test_the_teacher_gives_the_map_once_after_the_win_against_vera() -> void:
	var map: OverworldMap = load(MAPS_DIR + "classroom.tscn").instantiate()
	add_child_autofree(map)
	var teacher: Npc = map.get_node("Teacher")
	assert_eq(_talk(teacher, map), teacher.data.dialogue)
	map.progress.complete(&"beat_vera")
	assert_eq(_talk(teacher, map), teacher.data.gift_dialogue)
	assert_eq(map.inventory.count(MAP), 1)
	assert_eq(_talk(teacher, map), teacher.data.dialogue)
	assert_eq(map.inventory.count(MAP), 1)


func test_the_bag_puts_the_map_on_select() -> void:
	_map().inventory.add(MAP)
	_request(&"button_select")
	assert_false(_world_map.visible, "not on Select yet")
	_open_bag()
	var bag: Bag = _overworld.get_node("Bag")
	var line: Label = bag.get_node("List/Labels")
	assert_eq(line.text.strip_edges(), "WORLD MAP")
	_press(&"button_a")
	assert_eq(line.text, "WORLD MAP".rpad(25) + "ON")
	_close_bag()
	for action: StringName in [&"button_select", &"button_b", &"button_a", &"button_start"]:
		_request(&"button_select")
		assert_true(_world_map.visible)
		assert_false(_map().can_process())
		_press(action)
		assert_false(_world_map.visible, action)
		assert_true(_map().can_process())
	_open_bag()
	_press(&"button_a")
	_close_bag()
	_request(&"button_select")
	assert_false(_world_map.visible, "taken off again")


func test_select_waits_for_the_end_of_the_step() -> void:
	_map().inventory.add(MAP)
	_map().inventory.select_item = MAP
	var player: Player = _map().get_node("Player")
	Input.action_press(&"pad_right")
	simulate(player, 10, 0.0)
	_press(&"button_select")
	assert_false(_world_map.visible)
	for i in 20:
		if not _world_map.visible:
			simulate(player, 1, 0.0)
	Input.action_release(&"pad_right")
	assert_true(_world_map.visible)
	assert_eq(player.position, player.position.snapped(Vector2(16, 16)))


func test_the_item_on_select_is_saved() -> void:
	var inventory := Inventory.new()
	inventory.add(MAP)
	inventory.toggle_select(Item.find(MAP) as SelectItem)
	assert_eq(Inventory.from_data(inventory.to_data()).select_item, MAP)
	inventory.toggle_select(Item.find(MAP) as SelectItem)
	assert_eq(Inventory.from_data(inventory.to_data()).select_item, &"")
	for wrong: Variant in [null, 3, "rook_badge", "nothing", "world_map"]:
		var data := {"items": {"rook_badge": 1}, "select": wrong}
		assert_eq(Inventory.from_data(data).select_item, &"", str(wrong))


func test_shows_the_place_with_a_blinking_marker() -> void:
	var view: WorldMapView = _world_map.get_node("View")
	for place in _world_map.places:
		for map in place.maps:
			_world_map.open(map, StoryProgress.new())
			assert_eq((_world_map.get_node("Header/Name") as Label).text, place.name)
			assert_has(place.cells, view.marker_cell())
	assert_true(view.is_marker_shown())
	simulate(view, WorldMapView.BLINK_TICKS, 0.0)
	assert_false(view.is_marker_shown())
	simulate(view, WorldMapView.BLINK_TICKS, 0.0)
	assert_true(view.is_marker_shown())


func test_everything_up_to_the_furthest_place_is_known() -> void:
	var view: WorldMapView = _world_map.get_node("View")
	var progress := StoryProgress.new()
	_world_map.open("route_1", progress)
	assert_eq(view._known, 0)
	progress.visit("cave")
	_world_map.open("home_town", progress)
	assert_eq(view._known, 2, "Pawnfield and Route 1")
	progress = StoryProgress.from_data(progress.to_data())
	progress.visit("knightholm")
	_world_map.open("home_town", progress)
	assert_eq(view._known, _world_map.places.size())


func test_old_saves_know_the_places_of_their_story() -> void:
	var view: WorldMapView = _world_map.get_node("View")
	for case: Array in [
		[["beat_vera", "opened_town_gate"], 1],
		[["opened_town_gate", "beat_bruno"], 2],
		[["opened_town_gate", "solved_cave_stones"], 2],
		[["beat_torva", "opened_rookford_gate"], 3],
		[["opened_rookford_gate", "beat_pip_route_2"], 4],
		[["opened_rookford_gate", "opened_bay_gate"], 5],
		[["opened_bay_gate", "beat_pip_route_3"], 6],
		[["opened_bay_gate", "beat_solveig"], 7],
	]:
		var progress := StoryProgress.new()
		progress.visit("home_town")
		for step: String in case[0]:
			progress.complete(step)
		_world_map.open("home_town", progress)
		assert_eq(view._known, case[1], str(case[0]))


## Otherwise a place would show up too early.
func test_every_step_belongs_to_one_place() -> void:
	var seen: Array[StringName] = []
	for place in _world_map.places:
		for step in place.steps:
			assert_does_not_have(seen, step)
			seen.append(step)


func test_the_overworld_remembers_visited_maps() -> void:
	assert_true(_map().progress.has_visited("route_1"))
	assert_false(_map().progress.has_visited("rookford"))


func test_every_map_has_one_place() -> void:
	var maps: Array[String] = []
	for place in _world_map.places:
		maps.append_array(place.maps)
	for file in ResourceLoader.list_directory(MAPS_DIR):
		if not file.begins_with("test_"):
			assert_eq(maps.count(file.get_basename()), 1, file)
	for map in maps:
		assert_true(ResourceLoader.exists(MAPS_DIR + map + ".tscn"), map)


func test_places_lie_next_to_each_other_below_the_name() -> void:
	var seen: Array[Vector2i] = []
	for place in _world_map.places:
		assert_between(place.name.length(), 1, 20)
		for cell in place.cells:
			assert_does_not_have(seen, cell)
			assert_true(Rect2i(1, 3, 13, 6).has_point(cell), place.name)
			if seen:
				assert_eq((cell - seen[-1]).length_squared(), 1, place.name)
			seen.append(cell)


func _talk(npc: Npc, map: OverworldMap) -> Dialogue:
	return npc.interact(Vector2i.UP, map.progress, map.inventory)


func _map() -> OverworldMap:
	for child in _overworld.get_children():
		if child is OverworldMap:
			return child
	return null


func _open_bag() -> void:
	_request(&"button_start")
	_press(&"button_a")
	assert_true((_overworld.get_node("Bag") as Bag).visible)


func _close_bag() -> void:
	_press(&"button_b")
	_press(&"button_b")
	assert_true(_map().can_process())


## The player only answers at the next tick.
func _request(action: StringName) -> void:
	_press(action)
	simulate(_map().get_node("Player"), 1, 0.0)


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
