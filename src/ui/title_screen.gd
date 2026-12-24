class_name TitleScreen
extends Control
## First screen of the game. Start opens a menu, where the player also picks the language.

signal start_pressed(is_continued: bool)

const CONTINUE := "CONTINUE"
const NEW_GAME := "NEW GAME"
const LANGUAGE := "LANGUAGE"
## The menu is in the middle of the space below the logo.
const LOGO_BOTTOM := 64

## With a saved game the player chooses between it and a new one.
var has_save := false
## Can be replaced before the screen is used.
var language := GameLanguage.new()

var _entries: Array[String] = []
var _is_picking_language := false

@onready var _press_start: Label = $PressStart
@onready var _list: ChoiceList = $List


func _unhandled_input(event: InputEvent) -> void:
	if not _list.visible:
		if event.is_action_pressed(&"button_start"):
			_open_menu()
	elif (
		Input.is_action_just_pressed_by_event(&"button_a", event)
		or Input.is_action_just_pressed_by_event(&"button_start", event)
	):
		_confirm()
	elif Input.is_action_just_pressed_by_event(&"button_b", event):
		if _is_picking_language:
			_open_menu(LANGUAGE)
		else:
			_list.hide()


func _confirm() -> void:
	if _is_picking_language:
		language.choose(GameLanguage.NAMES.keys()[_list.selected])
		_open_menu(LANGUAGE)
	elif _entries[_list.selected] == LANGUAGE:
		_open_languages()
	else:
		# The screen may still be there for a moment.
		set_process_unhandled_input(false)
		start_pressed.emit(_entries[_list.selected] == CONTINUE)


func _open_menu(selected := "") -> void:
	_is_picking_language = false
	_entries = [NEW_GAME, LANGUAGE]
	if has_save:
		_entries.push_front(CONTINUE)
	_open_list(_entries, maxi(0, _entries.find(selected)))


func _open_languages() -> void:
	_is_picking_language = true
	_open_list(GameLanguage.NAMES.values(), GameLanguage.NAMES.keys().find(language.current()))


func _open_list(labels: Array[String], selected: int) -> void:
	_press_start.hide()
	_list.open(labels)
	_list.select(selected)
	_list.position = ((size + Vector2(0, LOGO_BOTTOM) - _list.size) / 2).floor()


func _on_blink_timer_timeout() -> void:
	_press_start.visible = not _press_start.visible and not _list.visible
