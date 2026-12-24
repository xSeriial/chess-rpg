class_name StonePuzzle
extends Node
## Solved when a boulder lies on every plate of the map. Until then the boulders are back at their
## places whenever the player comes in.

## The step of the story that is complete as soon as the puzzle is solved.
@export var solved_step: StringName
@export var solved: Dialogue


## A solved puzzle stays solved.
func restore(progress: StoryProgress) -> void:
	if not progress.is_complete(solved_step):
		return
	var boulders := _boulders()
	var plates := _plates()
	for i in mini(boulders.size(), plates.size()):
		boulders[i].position = plates[i].position


func is_solved() -> bool:
	var cells := _boulders().map(func(boulder: Boulder) -> Vector2i: return boulder.cell())
	return _plates().all(func(plate: Plate) -> bool: return plate.cell() in cells)


func _boulders() -> Array[Boulder]:
	var boulders: Array[Boulder] = []
	for child in get_parent().get_children():
		if child is Boulder:
			boulders.append(child)
	return boulders


func _plates() -> Array[Plate]:
	var plates: Array[Plate] = []
	for child in get_parent().get_children():
		if child is Plate:
			plates.append(child)
	return plates
