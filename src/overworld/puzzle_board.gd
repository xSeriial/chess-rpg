class_name PuzzleBoard
extends Sign
## A chess board with a puzzle. A mark shows that the player has solved it.

@onready var _mark: Sprite2D = $SolvedMark


func show_progress(progress: StoryProgress) -> void:
	super(progress)
	_mark.visible = progress.is_complete(later_step)
