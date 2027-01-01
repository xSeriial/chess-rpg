class_name TouchControls
extends Node2D
## GBA buttons for touch screens. They press the same input actions as a keyboard or gamepad,
## and hide while one of these is used.

## In the order of the sheets.
const PAD_FRAMES: Array[StringName] = [&"", &"pad_up", &"pad_down", &"pad_left", &"pad_right"]
const ROUND_BUTTONS: Array[StringName] = [&"button_a", &"button_b"]
const FLAT_BUTTONS: Array[StringName] = [
	&"button_l", &"button_r", &"button_start", &"button_select"
]
const COVERING_ALPHA := 0.5

## Sheets by size, as in TouchLayout.step_of().
@export var pads: Array[Texture2D] = []
@export var round_buttons: Array[Texture2D] = []
@export var flat_buttons: Array[Texture2D] = []

## Can be replaced before arrange() is called.
var settings := TouchSettings.new()
## While true, a TouchEditor uses the touches.
var is_editing := false:
	set(value):
		is_editing = value
		_release_all()

var _layout: TouchLayout
## The button each finger went down on. It stays the same until the finger is lifted.
var _buttons: Dictionary[int, StringName] = {}
## The action each finger presses.
var _actions: Dictionary[int, StringName] = {}


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()


func arrange(window: Vector2i, picture: Rect2i) -> void:
	_release_all()
	_layout = TouchLayout.new(window, picture, settings)
	show_layout()


func layout() -> TouchLayout:
	return _layout


## Call this after a change of the layout.
func show_layout() -> void:
	# The picture stays visible below the buttons.
	modulate.a = COVERING_ALPHA if _layout.covers_picture else 1.0
	queue_redraw()


func _notification(what: int) -> void:
	# No finger is reported as lifted while another app is in front.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_all()


func _input(event: InputEvent) -> void:
	if is_editing:
		return
	if event is InputEventScreenTouch:
		_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _buttons.get(drag.index) == TouchLayout.PAD:
			_press(drag.index, _layout.direction_at(drag.position))
	elif visible and _is_other_device(event):
		_release_all()
		hide()


func _touch(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		_press(event.index, &"")
		_buttons.erase(event.index)
		return
	if not visible:
		# The first touch only brings the buttons back, as nobody can aim at hidden ones.
		show()
		return
	var button := _layout.button_at(event.position)
	_buttons[event.index] = button
	_press(event.index, _layout.direction_at(event.position) if button == _layout.PAD else button)


## Volume keys and the like do not count.
func _is_other_device(event: InputEvent) -> bool:
	if not (
		event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion
	):
		return false
	var actions: Array[StringName] = PAD_FRAMES.slice(1) + ROUND_BUTTONS + FLAT_BUTTONS
	return actions.any(func(action: StringName) -> bool: return event.is_action_pressed(action))


## Changes the action of a finger. An empty name releases it.
func _press(finger: int, action: StringName) -> void:
	var before: StringName = _actions.get(finger, &"")
	if action == before:
		return
	_actions.erase(finger)
	# Another finger can still be on the same button.
	if before and before not in _actions.values():
		_send(before, false)
	if action:
		if action not in _actions.values():
			_send(action, true)
		_actions[finger] = action
	queue_redraw()


func _release_all() -> void:
	for finger: int in _actions.keys():
		_press(finger, &"")
	_buttons.clear()


func _send(action: StringName, is_pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = is_pressed
	Input.parse_input_event(event)


func _draw() -> void:
	if _layout == null:
		return
	var pressed := _actions.values()
	var direction := PAD_FRAMES.find_custom(
		func(action: StringName) -> bool: return action and action in pressed
	)
	_draw_frame(TouchLayout.PAD, pads, Vector2i(5, 1), Vector2i(maxi(direction, 0), 0))
	for i in ROUND_BUTTONS.size():
		var button := ROUND_BUTTONS[i]
		_draw_frame(button, round_buttons, Vector2i(2, 2), Vector2i(i, int(button in pressed)))
	for i in FLAT_BUTTONS.size():
		var button := FLAT_BUTTONS[i]
		_draw_frame(button, flat_buttons, Vector2i(4, 2), Vector2i(i, int(button in pressed)))


## grid is the number of columns and rows of the sheets.
func _draw_frame(
	button: StringName, sheets: Array[Texture2D], grid: Vector2i, frame: Vector2i
) -> void:
	var sheet := sheets[_layout.step_of(button)]
	var size := Vector2i(sheet.get_size()) / grid
	draw_texture_rect_region(sheet, _layout.rects[button], Rect2(frame * size, size))
