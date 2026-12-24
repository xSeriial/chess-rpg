class_name Boulder
extends Interactable
## A heavy stone. The player pushes it one cell further by walking against it.

signal stopped

@export var dialogue: Dialogue

var _walker: GridWalker


## Slides to the next cell and emits stopped there.
func slide(direction: Vector2i) -> void:
	_walker = GridWalker.new(cell(), func(_cell: Vector2i) -> bool: return false)
	_walker.facing = direction


func interact(
	_player_facing: Vector2i, _progress: StoryProgress, _inventory: Inventory
) -> Dialogue:
	return dialogue


func _physics_process(_delta: float) -> void:
	if _walker == null:
		return
	_walker.tick(_walker.facing, false)
	position = _walker.pixel_position()
	if _walker.is_on_tile():
		_walker = null
		stopped.emit()
