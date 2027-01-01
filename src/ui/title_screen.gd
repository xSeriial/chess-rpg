class_name TitleScreen
extends Control
## First screen of the game. Start opens a menu, where the player also picks the language and
## the art.

signal start_pressed(is_continued: bool)

const CONTINUE := "CONTINUE"
const NEW_GAME := "NEW GAME"
const LANGUAGE := "LANGUAGE"
const ART := "ART"
## The menu is in the middle of the space below the logo.
const LOGO_BOTTOM := 64

## With a saved game the player chooses between it and a new one.
var has_save := false
## Can be replaced before the screen is used.
var language := GameLanguage.new()
## Can be replaced before the screen is used.
var art := ArtStyle.new()

var _entries: Array[String] = []
## The entry whose choices are open: LANGUAGE, ART or nothing.
var _setting := ""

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
		if _setting:
			_open_menu(_setting)
		else:
			_list.hide()


func _confirm() -> void:
	var entry := _setting if _setting else _entries[_list.selected]
	if _setting:
		if entry == LANGUAGE:
			language.choose(GameLanguage.NAMES.keys()[_list.selected])
		else:
			art.choose(ArtStyle.NAMES.keys()[_list.selected])
		_open_menu(entry)
	elif entry == LANGUAGE:
		_open_setting(entry, GameLanguage.NAMES, language.current())
	elif entry == ART:
		_open_setting(entry, ArtStyle.NAMES, art.current())
	else:
		# The screen may still be there for a moment.
		set_process_unhandled_input(false)
		start_pressed.emit(entry == CONTINUE)


func _open_menu(selected := "") -> void:
	_setting = ""
	_entries = [NEW_GAME, LANGUAGE, ART]
	if has_save:
		_entries.push_front(CONTINUE)
	_open_list(_entries, maxi(0, _entries.find(selected)))


func _open_setting(entry: String, names: Dictionary[String, String], current: String) -> void:
	_setting = entry
	_open_list(names.values(), names.keys().find(current))


func _open_list(labels: Array[String], selected: int) -> void:
	_press_start.hide()
	_list.open(labels)
	_list.select(selected)
	_list.position = ((size + Vector2(0, LOGO_BOTTOM) - _list.size) / 2).floor()


func _on_blink_timer_timeout() -> void:
	_press_start.visible = not _press_start.visible and not _list.visible
