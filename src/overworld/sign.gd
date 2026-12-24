class_name Sign
extends Interactable
## A sign the player can read, or a thing to look at. Without an image the tile below shows it.

@export var dialogue: Dialogue
## Replaces the dialogue as soon as the step of the story is complete.
@export var later_dialogue: Dialogue
@export var later_step: StringName


func interact(_player_facing: Vector2i, progress: StoryProgress, _inventory: Inventory) -> Dialogue:
	if later_dialogue and progress.is_complete(later_step):
		return later_dialogue
	return dialogue
