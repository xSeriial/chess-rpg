class_name Door
extends Marker2D
## A cell that leads to a door on another map. Its look comes from the tiles below it.

@export_file("*.tscn") var target_map: String
## Name of the door node on the target map.
@export var target_door: StringName
## Where the player goes when they come out. In the order of Player.SHEET_ROWS.
@export_enum("Down", "Up", "Left", "Right") var exit_facing := 0
## The door is locked until this step of the story is complete. Always open if it is empty.
@export var open_step: StringName
## Shown when the player presses A in front of the locked door.
@export var locked_dialogue: Dialogue


func cell() -> Vector2i:
	return Vector2i(position) / GridWalker.TILE_SIZE


func is_locked(progress: StoryProgress) -> bool:
	return open_step and not progress.is_complete(open_step)


func exit_direction() -> Vector2i:
	return Player.SHEET_ROWS[exit_facing]
