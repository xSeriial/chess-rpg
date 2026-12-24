class_name Npc
extends Interactable
## A person on a map. Turns towards the player to talk.

@export var data: NpcData
## In the order of Player.SHEET_ROWS.
@export_enum("Down", "Up", "Left", "Right") var start_facing := 0
## The person is not there before this step of the story is complete. Always there if it is empty.
@export var appear_step: StringName

@onready var _sprite: CharacterSprite = $Sprite


func _ready() -> void:
	_sprite.set_sheet(data.image)
	_sprite.face(Player.SHEET_ROWS[start_facing])


func _physics_process(_delta: float) -> void:
	_sprite.idle()


func is_present(progress: StoryProgress) -> bool:
	return not appear_step or progress.is_complete(appear_step)


func interact(player_facing: Vector2i, progress: StoryProgress) -> Dialogue:
	_sprite.face(-player_facing)
	if data.last_dialogue and progress.is_complete(data.last_step):
		return data.last_dialogue
	if data.later_dialogue and progress.is_complete(data.later_step):
		return data.later_dialogue
	return data.dialogue
