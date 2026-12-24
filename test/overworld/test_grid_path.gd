extends GutTest

## The field is 5 cells wide and high, with a wall in the middle column that is open at the bottom.
const SIZE := 5


func test_finds_the_shortest_way_around_a_wall() -> void:
	var way := GridPath.find(Vector2i(1, 0), Vector2i(3, 0), _is_blocked)
	assert_eq(way.size(), 10)
	assert_eq(way[-1], Vector2i(3, 0))
	var last := Vector2i(1, 0)
	for cell in way:
		assert_false(_is_blocked(cell))
		assert_eq((cell - last).length_squared(), 1, "one step at a time")
		last = cell


func test_empty_without_a_way() -> void:
	assert_eq(GridPath.find(Vector2i(1, 0), Vector2i(9, 9), _is_blocked).size(), 0)
	assert_eq(GridPath.find(Vector2i(1, 0), Vector2i(1, 0), _is_blocked).size(), 0)


func _is_blocked(cell: Vector2i) -> bool:
	var is_wall := cell.x == 2 and cell.y < SIZE - 1
	return is_wall or not Rect2i(0, 0, SIZE, SIZE).has_point(cell)
