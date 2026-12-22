class_name TitleScreen
extends Control
## First screen of the game.

@onready var _press_start: Label = $PressStart


func _on_blink_timer_timeout() -> void:
	_press_start.visible = not _press_start.visible
