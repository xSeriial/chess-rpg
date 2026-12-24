class_name Npc
extends Interactable
## A person on a map. Turns towards the player to talk.

@export var data: NpcData
## In the order of Player.SHEET_ROWS.
@export_enum("Down", "Up", "Left", "Right") var start_facing := 0

@onready var _sprite: CharacterSprite = $Sprite


func _ready() -> void:
	_sprite.set_sheet(data.image)
	_sprite.face(Player.SHEET_ROWS[start_facing])


func _physics_process(_delta: float) -> void:
	_sprite.idle()


func interact(player_facing: Vector2i) -> Dialogue:
	_sprite.face(-player_facing)
	return data.dialogue
