@abstract class_name MapTest
extends GutTest
## Helpers for tests of a single map.

var map: OverworldMap


func load_map(path: String) -> void:
	map = load(path).instantiate()
	add_child_autofree(map)


func reachable_cells(start: Vector2i) -> Dictionary[Vector2i, bool]:
	var reached: Dictionary[Vector2i, bool] = {start: true}
	var open: Array[Vector2i] = [start]
	while open:
		var cell: Vector2i = open.pop_back()
		for direction in Player.SHEET_ROWS:
			var next := cell + direction
			if next not in reached and not map.is_blocked(next):
				reached[next] = true
				open.append(next)
	return reached


## Half a screen of border keeps the void around the map out of view.
func assert_void_is_out_of_view(reached: Dictionary[Vector2i, bool]) -> void:
	var edge: Rect2i = map.get_node("Ground").get_used_rect()
	var inside := edge.grow_individual(-7, -5, -7, -5)
	assert_true(reached.keys().all(func(cell: Vector2i) -> bool: return inside.has_point(cell)))


## Returns the scripts of everyone on the map.
func assert_everyone_can_be_talked_to(start: Vector2i) -> Array[Script]:
	var reached := reachable_cells(start)
	var kinds: Array[Script] = []
	for child in map.get_children():
		var interactable := child as Interactable
		if interactable == null:
			continue
		kinds.append(interactable.get_script())
		var cell := interactable.cell()
		assert_true(
			Player.SHEET_ROWS.any(func(side: Vector2i) -> bool: return cell + side in reached),
			"way to " + interactable.name
		)
		assert_false(
			interactable.interact(Vector2i.UP, map.progress, map.inventory).pages.is_empty(),
			interactable.name
		)
	return kinds
