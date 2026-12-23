class_name Npc
extends Interactable
## A person on a map. Turns towards the player to talk.

@export var data: NpcData
## In the order of Player.SHEET_ROWS.
@export_enum("Down", "Up", "Left", "Right") var start_facing := 0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	_sprite.texture = data.image
	_sprite.frame_coords.y = start_facing


func interact(player_facing: Vector2i) -> Dialogue:
	_sprite.frame_coords.y = Player.SHEET_ROWS.find(-player_facing)
	return data.dialogue
