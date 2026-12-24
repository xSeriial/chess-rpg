class_name Companion
extends Node2D
## The rescued dog. It walks one cell behind the player, and never blocks the way. While it is
## on the cell of the player, it is hidden.

const RESCUED_STEP := &"rescued_dog"

## Opens when the player talks to the dog.
@export var dialogue: Dialogue

var _player: Player
var _cell: Vector2i
var _facing := Vector2i.DOWN
## True while it walks to its cell, together with the step of the player.
var _is_walking := false

@onready var _sprite: CharacterSprite = $Sprite


## Call this once, when the dog is on the map.
func follow(player: Player) -> void:
	_player = player
	_player.step_started.connect(_on_player_step_started)
	hide_behind_player()


func cell() -> Vector2i:
	return _cell


func hide_behind_player() -> void:
	stand_at(_player.cell())
	hide()


func stand_at(new_cell: Vector2i) -> void:
	_cell = new_cell
	_is_walking = false
	position = _cell * GridWalker.TILE_SIZE
	show()


func turn(direction: Vector2i) -> void:
	_facing = direction
	_sprite.face(direction)


func _ready() -> void:
	# After the player, so that both are always equally far.
	process_physics_priority = 1


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var pixels_left := _player.pixels_left() if _is_walking else 0
	position = _cell * GridWalker.TILE_SIZE - _facing * pixels_left
	if pixels_left == 0:
		_is_walking = false
		_sprite.idle()
	else:
		_sprite.walk(_player.stride())


## The dog goes where the player comes from.
func _on_player_step_started(from: Vector2i) -> void:
	show()
	if from != _cell:
		turn(from - _cell)
		_cell = from
		_is_walking = true
