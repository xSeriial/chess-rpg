class_name TitleScreen
extends Control
## First screen of the game.

signal start_pressed

@onready var _press_start: Label = $PressStart


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"button_start"):
		start_pressed.emit()


func _on_blink_timer_timeout() -> void:
	_press_start.visible = not _press_start.visible
