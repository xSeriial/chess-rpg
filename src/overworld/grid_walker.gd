class_name GridWalker
extends RefCounted
## Walks tile by tile. One tick is one GBA frame, and all positions are whole pixels.

const TILE_SIZE := 16
const WALK_SPEED := 1
const RUN_SPEED := 2
## A tap shorter than this only turns.
const TURN_TICKS := 6

## The tile the walker stands on. During a step this is already the next tile.
var cell: Vector2i
var facing := Vector2i.DOWN

## True if the last tick wanted to go to a blocked tile.
var is_bumping := false

var _is_blocked: Callable
var _speed := WALK_SPEED
var _pixels_left := 0
var _turn_ticks_left := 0
var _is_walking := false
var _foot := 2


## is_blocked takes a cell and returns true if nobody can walk there.
func _init(start_cell: Vector2i, is_blocked: Callable) -> void:
	cell = start_cell
	_is_blocked = is_blocked


## direction is one of the four Vector2i directions, or zero to stand still.
func tick(direction: Vector2i, run: bool) -> void:
	is_bumping = false
	if _turn_ticks_left > 0:
		_turn_ticks_left -= 1
		return
	if _pixels_left == 0:
		_begin(direction, run)
	if _pixels_left > 0:
		_pixels_left -= _speed


func pixel_position() -> Vector2i:
	return cell * TILE_SIZE - facing * _pixels_left


## The tile in front of the walker.
func faced_cell() -> Vector2i:
	return cell + facing


## False during a step.
func is_on_tile() -> bool:
	return _pixels_left == 0


## How far the tile is still away during a step.
func pixels_left() -> int:
	return _pixels_left


## 0 stands, 1 steps left and 2 steps right. The feet alternate with every tile.
func stride() -> int:
	return _foot if _pixels_left > TILE_SIZE / 2 else 0


func _begin(direction: Vector2i, run: bool) -> void:
	var was_walking := _is_walking
	_is_walking = false
	if direction == Vector2i.ZERO:
		return
	if direction != facing:
		facing = direction
		if not was_walking:
			_turn_ticks_left = TURN_TICKS
			return
	if _is_blocked.call(cell + direction):
		is_bumping = true
		return
	cell += direction
	_is_walking = true
	_speed = RUN_SPEED if run else WALK_SPEED
	_pixels_left = TILE_SIZE
	_foot = 3 - _foot
