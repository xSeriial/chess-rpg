@abstract class_name Interactable
extends Node2D
## Something on a map that blocks its cell and opens a dialogue when the player presses A.

## Not there before this step of the story is complete. Always there if it is empty.
@export var appear_step: StringName


func cell() -> Vector2i:
	return Vector2i(position) / GridWalker.TILE_SIZE


func is_present(progress: StoryProgress) -> bool:
	return not appear_step or progress.is_complete(appear_step)


## Call this whenever the story goes on.
func show_progress(progress: StoryProgress) -> void:
	visible = is_present(progress)


## player_facing is the direction the player looks in.
@abstract
func interact(player_facing: Vector2i, progress: StoryProgress, inventory: Inventory) -> Dialogue
