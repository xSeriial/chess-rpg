extends MapTest
## The home town and the player's room, where the game starts.

const TOWN := "res://src/overworld/maps/home_town.tscn"
const ROOM := "res://src/overworld/maps/player_room.tscn"
const BUILDINGS: Array[String] = [
	"FriendHouse", "PlayerHouse", "School", "Shop", "TownHouse1", "TownHouse2"
]


func test_a_new_game_starts_in_the_room() -> void:
	var overworld: Overworld = load("res://src/overworld/overworld.tscn").instantiate()
	assert_eq(overworld.first_map, ROOM)
	overworld.free()


func test_the_way_from_the_start_leads_to_the_town() -> void:
	load_map(ROOM)
	var exit: Door = map.get_node("Exit")
	assert_has(reachable_cells(_start()), exit.cell())
	assert_eq(exit.target_map, TOWN)


func test_every_building_has_its_own_image() -> void:
	load_map(TOWN)
	var names: Array[String] = []
	var images: Array[String] = []
	for building in _buildings():
		names.append(building.name)
		var image := building.texture.resource_path
		assert_does_not_have(images, image)
		assert_true(image.begins_with("res://assets/buildings/"), image)
		images.append(image)
	names.sort()
	assert_eq(names, BUILDINGS)


func test_every_building_has_a_door_the_player_can_reach() -> void:
	load_map(TOWN)
	var reached := reachable_cells(_start())
	for building in _buildings():
		var door: Node2D = map.get_node(building.name + "Door")
		var cell := Vector2i(door.position) / GridWalker.TILE_SIZE
		var cells := building.cells()
		assert_true(cells.has_point(cell), door.name + " is in the building")
		assert_eq(cell.y, cells.end.y - 1, door.name + " is at the bottom")
		assert_has(reached, cell + Vector2i.DOWN, door.name)
		assert_eq(door is Door, building.name in ["PlayerHouse", "School", "Shop"], door.name)


func test_everyone_can_be_talked_to() -> void:
	load_map(TOWN)
	var kinds := assert_everyone_can_be_talked_to(_start())
	assert_has(kinds, Npc)
	assert_has(kinds, Sign)


func test_the_player_cannot_leave_the_town() -> void:
	load_map(TOWN)
	assert_void_is_out_of_view(reachable_cells(_start()))


func _start() -> Vector2i:
	return Vector2i((map.get_node("Player") as Player).position) / GridWalker.TILE_SIZE


func _buildings() -> Array[Building]:
	var buildings: Array[Building] = []
	for child in map.get_children():
		if child is Building:
			buildings.append(child)
	return buildings
