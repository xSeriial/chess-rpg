class_name Sign
extends Interactable
## A sign the player can read.

@export var dialogue: Dialogue


func interact(_player_facing: Vector2i) -> Dialogue:
	return dialogue
