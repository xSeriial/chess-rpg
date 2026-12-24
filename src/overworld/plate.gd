class_name Plate
extends Sprite2D
## A place on the floor for a boulder. See StonePuzzle.


func cell() -> Vector2i:
	return Vector2i(position) / GridWalker.TILE_SIZE
