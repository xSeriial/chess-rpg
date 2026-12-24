@tool
class_name Building
extends Sprite2D
## A building shown as one image. Its position is the bottom left cell, and it blocks every cell
## that the image covers. Runs in the editor too, so an image of any size stands on that cell.


func _init() -> void:
	centered = false
	texture_changed.connect(_stand_on_cell)


func _ready() -> void:
	_stand_on_cell()


## The cells below the image. None without an image.
func cells() -> Rect2i:
	if texture == null:
		return Rect2i()
	var size := Vector2i((texture.get_size() / GridWalker.TILE_SIZE).ceil())
	var bottom_left := Vector2i(position) / GridWalker.TILE_SIZE
	return Rect2i(bottom_left + Vector2i(0, 1 - size.y), size)


func _stand_on_cell() -> void:
	if texture:
		offset = Vector2(0, GridWalker.TILE_SIZE - texture.get_height())
