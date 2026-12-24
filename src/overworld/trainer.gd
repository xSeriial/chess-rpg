class_name Trainer
extends Npc
## Challenges the player on sight. Whoever did not lose waits for the player to come back.

const SURPRISED_TICKS := 30

## How many cells the trainer looks ahead. With 0 the trainer waits until the player talks.
@export_range(0, 8) var sight := 4

## False after a game, so that the player can go on after a loss.
var _is_watching := true
var _surprised_ticks := 0

@onready var _exclamation: Sprite2D = $Exclamation


func challenge() -> DialogueChoice:
	return (data as TrainerData).challenge


func is_beaten(progress: StoryProgress) -> bool:
	return progress.is_complete(challenge().win_step)


## The player is in front of the trainer, close enough and not hidden by anything.
func sees(target: Vector2i, progress: StoryProgress, is_blocked: Callable) -> bool:
	if not _is_watching or not visible or is_beaten(progress):
		return false
	for distance in range(1, sight + 1):
		var seen := cell() + Player.SHEET_ROWS[start_facing] * distance
		if seen == target:
			return true
		if is_blocked.call(seen):
			return false
	return false


## Walks up to the player and emits arrived in front of them.
func approach(target: Vector2i) -> void:
	var direction := Player.SHEET_ROWS[start_facing]
	var way: Array[Vector2i] = []
	var next := cell() + direction
	while next != target:
		way.append(next)
		next += direction
	walk(way)
	_surprised_ticks = SURPRISED_TICKS
	_exclamation.show()


func interact(player_facing: Vector2i, progress: StoryProgress, inventory: Inventory) -> Dialogue:
	_is_watching = false
	return super(player_facing, progress, inventory)


func _physics_process(delta: float) -> void:
	if _surprised_ticks > 0:
		_surprised_ticks -= 1
		return
	_exclamation.hide()
	super(delta)
