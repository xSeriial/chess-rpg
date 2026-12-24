class_name ButtonScreen
extends CanvasLayer
## Full screen where the player picks a key or a gamepad button for every button of the game.

signal closed
## The player wants to change the touch buttons.
signal touch_chosen

const VISIBLE_ROWS := 4
const RESET := "RESET ALL"
const TOUCH := "TOUCH BUTTONS"
const LABEL_COLUMNS := 8
const KEY_COLUMNS := 12

## {button} stands for the name of the button.
@export var press_text := ""
@export var change_text := ""
@export var reset_text := ""
@export var touch_text := ""

## The last entry is only there with a touch screen.
var has_touch := DisplayServer.is_touchscreen_available()

var _settings: ButtonSettings
## The button that waits for a key. Empty most of the time.
var _waiting := &""

@onready var _list: ChoiceList = $List
@onready var _description: Label = $Description/Text


func _ready() -> void:
	_list.selection_changed.connect(_describe)


func open(settings: ButtonSettings) -> void:
	_settings = settings
	var frame := _list.size
	_list.open(_labels(), VISIBLE_ROWS)
	_list.size = frame
	show()


## Comes before the game reads the event, as any key can be the new one.
func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		return
	get_viewport().set_input_as_handled()
	# Escape and the touch buttons keep everything as it is.
	var key := event as InputEventKey
	if key == null or key.physical_keycode != KEY_ESCAPE:
		_settings.assign(_waiting, event)
	_waiting = &""
	_list.set_process_unhandled_input(true)
	_list.relabel(_labels())


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if Input.is_action_just_pressed_by_event(&"button_a", event):
		get_viewport().set_input_as_handled()
		_confirm()
		return
	for action: StringName in [&"button_b", &"button_start"]:
		if Input.is_action_just_pressed_by_event(action, event):
			get_viewport().set_input_as_handled()
			hide()
			closed.emit()
			return


func _confirm() -> void:
	if _is_touch(_list.selected):
		touch_chosen.emit()
		return
	if _is_reset(_list.selected):
		_settings.reset()
		_list.relabel(_labels())
		return
	_waiting = ButtonSettings.LABELS.keys()[_list.selected]
	_list.set_process_unhandled_input(false)
	var label := tr(ButtonSettings.LABELS[_waiting])
	_description.text = tr(press_text).format({"button": label})


func _describe(index: int) -> void:
	if _is_touch(index):
		_description.text = tr(touch_text)
	else:
		_description.text = tr(reset_text if _is_reset(index) else change_text)


func _is_reset(index: int) -> bool:
	return index == ButtonSettings.LABELS.size()


func _is_touch(index: int) -> bool:
	return index > ButtonSettings.LABELS.size()


func _labels() -> Array[String]:
	var labels: Array[String] = []
	for button in ButtonSettings.LABELS:
		var label := tr(ButtonSettings.LABELS[button]).rpad(LABEL_COLUMNS)
		var key := _settings.key_name(button).left(KEY_COLUMNS - 1).rpad(KEY_COLUMNS)
		labels.append(label + key + "PAD %d" % _settings.gamepad_number(button))
	labels.append(RESET)
	if has_touch:
		labels.append(TOUCH)
	return labels
