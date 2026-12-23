extends GutTest

const START := Vector2i(3, 3)
const WALL := Vector2i(3, 5)

var _walker: GridWalker


func before_each() -> void:
	_walker = GridWalker.new(START, func(cell: Vector2i) -> bool: return cell == WALL)


func test_a_step_moves_one_pixel_per_tick_to_the_next_tile() -> void:
	for pixel in range(1, 17):
		_walker.tick(Vector2i.DOWN, false)
		assert_eq(_walker.pixel_position(), START * 16 + Vector2i(0, pixel))
	assert_eq(_walker.cell, START + Vector2i.DOWN)


func test_a_step_always_ends_on_a_tile() -> void:
	_walker.tick(Vector2i.DOWN, false)
	_tick(Vector2i.ZERO, 30)
	assert_eq(_walker.pixel_position(), (START + Vector2i.DOWN) * 16)


func test_running_is_twice_as_fast() -> void:
	_tick(Vector2i.DOWN, 8, true)
	assert_eq(_walker.pixel_position(), (START + Vector2i.DOWN) * 16)


func test_run_button_does_not_change_a_started_step() -> void:
	_walker.tick(Vector2i.DOWN, false)
	_walker.tick(Vector2i.DOWN, true)
	assert_eq(_walker.pixel_position(), START * 16 + Vector2i(0, 2))


func test_a_tap_only_turns() -> void:
	for direction: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		_walker.tick(direction, false)
		_tick(Vector2i.ZERO, 30)
		assert_eq(_walker.facing, direction)
		assert_eq(_walker.cell, START)


func test_holding_a_new_direction_turns_and_then_walks() -> void:
	_tick(Vector2i.LEFT, 1 + GridWalker.TURN_TICKS)
	assert_eq(_walker.cell, START)
	_tick(Vector2i.LEFT, 16)
	assert_eq(_walker.pixel_position(), (START + Vector2i.LEFT) * 16)


func test_turns_without_a_pause_while_walking() -> void:
	_tick(Vector2i.DOWN, 16)
	_tick(Vector2i.RIGHT, 16)
	assert_eq(_walker.pixel_position(), (START + Vector2i(1, 1)) * 16)


func test_blocked_cells_stop_the_walker() -> void:
	_tick(Vector2i.DOWN, 60)
	assert_eq(_walker.pixel_position(), (WALL + Vector2i.UP) * 16)
	assert_eq(_walker.stride(), 0)


func test_turns_towards_a_blocked_cell() -> void:
	_walker.cell = WALL + Vector2i.RIGHT
	_tick(Vector2i.LEFT, 30)
	assert_eq(_walker.facing, Vector2i.LEFT)
	assert_eq(_walker.cell, WALL + Vector2i.RIGHT)


func test_feet_alternate_with_every_tile() -> void:
	var strides: Array[int] = []
	for tile in 3:
		_walker.tick(Vector2i.RIGHT if tile else Vector2i.DOWN, false)
		strides.append(_walker.stride())
		_tick(Vector2i.RIGHT, 15)
		strides.append(_walker.stride())
	assert_eq(strides, [1, 0, 2, 0, 1, 0] as Array[int])


func test_knows_the_faced_cell_and_when_a_step_is_over() -> void:
	assert_eq(_walker.faced_cell(), START + Vector2i.DOWN)
	assert_true(_walker.is_on_tile())
	_tick(Vector2i.DOWN, 15)
	assert_false(_walker.is_on_tile())
	_tick(Vector2i.DOWN, 1)
	assert_true(_walker.is_on_tile())


func _tick(direction: Vector2i, times: int, run := false) -> void:
	for i in times:
		_walker.tick(direction, run)
