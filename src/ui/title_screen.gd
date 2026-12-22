class_name TitleScreen
extends Control
## First screen of the game.

const FIRST_MAP := "res://src/overworld/maps/test_map.tscn"

@onready var _press_start: Label = $PressStart


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"button_start"):
		get_tree().change_scene_to_file(FIRST_MAP)


func _on_blink_timer_timeout() -> void:
	_press_start.visible = not _press_start.visible
