class_name Player
extends Node2D
## The player on a map. Walks with the D-pad, runs while B is held and interacts with A.
## Start asks for the menu, and Select for the item on it.

## A was pressed while the player faces this cell.
signal interacted(cell: Vector2i, facing: Vector2i)
## A step begins at this cell.
signal step_started(from: Vector2i)
## A step to this cell is over.
signal stepped(cell: Vector2i)
## The player walks against this blocked cell.
signal bumped(cell: Vector2i, facing: Vector2i)
## Start was pressed. During a step, this waits until the step is over.
signal menu_requested
## Select was pressed. Waits for the end of the step as well.
signal select_requested

const DIRECTIONS: Dictionary[StringName, Vector2i] = {
	&"pad_down": Vector2i.DOWN,
	&"pad_up": Vector2i.UP,
	&"pad_left": Vector2i.LEFT,
	&"pad_right": Vector2i.RIGHT,
}
## Rows of the character sheet from top to bottom.
const SHEET_ROWS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]

## While true, the player stands still and ignores the buttons.
var is_busy := false:
	set(value):
		is_busy = value
		_request = &""

var _walker: GridWalker
## The signal to send when the player stands on a tile.
var _request := &""
## Held directions, the newest one first.
var _held: Array[Vector2i] = []

@onready var _sprite: CharacterSprite = $Sprite
@onready var _clothes: CharacterSprite = $Clothes


## Puts the player on a cell. is_blocked takes a cell and returns true if it is solid.
func enter(cell: Vector2i, is_blocked: Callable, facing := Vector2i.DOWN) -> void:
	_walker = GridWalker.new(cell, is_blocked)
	_walker.facing = facing
	_sprite.walk(0)
	_show_walker()


## Puts clothes over the player. Null takes them off.
func dress(clothes: Cosmetic) -> void:
	_clothes.visible = clothes != null
	if clothes:
		_clothes.set_sheet(clothes.picture)
		_clothes.copy_frame(_sprite)


func turn(direction: Vector2i) -> void:
	_walker.facing = direction
	_show_walker()


func cell() -> Vector2i:
	return _walker.cell


func facing() -> Vector2i:
	return _walker.facing


## How far the next cell is still away during a step.
func pixels_left() -> int:
	return _walker.pixels_left()


func stride() -> int:
	return _walker.stride()


func _physics_process(_delta: float) -> void:
	if _walker == null:
		return
	var was_on_tile := _walker.is_on_tile()
	if _request and was_on_tile:
		var request := _request
		_request = &""
		emit_signal(request)
		return
	var direction := Vector2i.ZERO if is_busy else _read_direction()
	_walker.tick(direction, Input.is_action_pressed(&"button_b"))
	if was_on_tile and not _walker.is_on_tile():
		step_started.emit(_walker.cell - _walker.facing)
	if was_on_tile and _walker.is_on_tile():
		_sprite.idle()
	else:
		_sprite.walk(_walker.stride())
	_show_walker()
	if _walker.is_on_tile() and not was_on_tile:
		stepped.emit(_walker.cell)
	elif _walker.is_bumping:
		bumped.emit(_walker.faced_cell(), _walker.facing)


func _unhandled_input(event: InputEvent) -> void:
	if is_busy or _walker == null:
		return
	if Input.is_action_just_pressed_by_event(&"button_start", event):
		_request = &"menu_requested"
	elif Input.is_action_just_pressed_by_event(&"button_select", event):
		_request = &"select_requested"
	elif not _walker.is_on_tile() or _request:
		return
	elif Input.is_action_just_pressed_by_event(&"button_a", event):
		get_viewport().set_input_as_handled()
		interacted.emit(_walker.faced_cell(), _walker.facing)


func _read_direction() -> Vector2i:
	for action in DIRECTIONS:
		var direction := DIRECTIONS[action]
		if not Input.is_action_pressed(action):
			_held.erase(direction)
		elif direction not in _held:
			_held.push_front(direction)
	return _held[0] if _held else Vector2i.ZERO


func _show_walker() -> void:
	position = _walker.pixel_position()
	_sprite.face(_walker.facing)
	_clothes.copy_frame(_sprite)
