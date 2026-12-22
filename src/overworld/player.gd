class_name Player
extends Node2D
## The player on a map. Walks with the D-pad and runs while B is held.

const DIRECTIONS: Dictionary[StringName, Vector2i] = {
	&"pad_down": Vector2i.DOWN,
	&"pad_up": Vector2i.UP,
	&"pad_left": Vector2i.LEFT,
	&"pad_right": Vector2i.RIGHT,
}
## Rows of the character sheet from top to bottom.
const SHEET_ROWS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]

var _walker: GridWalker
## Held directions, the newest one first.
var _held: Array[Vector2i] = []

@onready var _sprite: Sprite2D = $Sprite


## Puts the player on a cell. is_blocked takes a cell and returns true if it is solid.
func enter(cell: Vector2i, is_blocked: Callable) -> void:
	_walker = GridWalker.new(cell, is_blocked)
	_show_walker()


func _physics_process(_delta: float) -> void:
	if _walker == null:
		return
	_walker.tick(_read_direction(), Input.is_action_pressed(&"button_b"))
	_show_walker()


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
	_sprite.frame_coords = Vector2i(_walker.stride(), SHEET_ROWS.find(_walker.facing))
