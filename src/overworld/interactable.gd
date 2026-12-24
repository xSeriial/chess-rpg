@abstract class_name Interactable
extends Node2D
## Something on a map that blocks its cell and opens a dialogue when the player presses A.


func cell() -> Vector2i:
	return Vector2i(position) / GridWalker.TILE_SIZE


## player_facing is the direction the player looks in.
@abstract func interact(player_facing: Vector2i, progress: StoryProgress) -> Dialogue
