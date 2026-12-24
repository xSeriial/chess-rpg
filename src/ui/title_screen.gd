class_name TitleScreen
extends Control
## First screen of the game.

signal start_pressed(is_continued: bool)

const ENTRIES: Array[String] = ["CONTINUE", "NEW GAME"]

## With a saved game the player chooses between it and a new one.
var has_save := false

@onready var _press_start: Label = $PressStart
@onready var _list: ChoiceList = $List


func _unhandled_input(event: InputEvent) -> void:
	if _list.visible:
		if (
			Input.is_action_just_pressed_by_event(&"button_a", event)
			or Input.is_action_just_pressed_by_event(&"button_start", event)
		):
			start_pressed.emit(_list.selected == 0)
		elif Input.is_action_just_pressed_by_event(&"button_b", event):
			_list.hide()
	elif event.is_action_pressed(&"button_start"):
		if has_save:
			_press_start.hide()
			_list.open(ENTRIES)
			_list.position = (size - _list.size).floor() / 2 + Vector2(0, 24)
		else:
			start_pressed.emit(false)


func _on_blink_timer_timeout() -> void:
	_press_start.visible = not _press_start.visible and not _list.visible
