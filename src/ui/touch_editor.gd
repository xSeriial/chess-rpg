class_name TouchEditor
extends Node2D
## Lies over the picture while the player changes the touch buttons. Dragging a button moves it,
## and a tap gives it another size. Two fields in the middle reset the layout and go back.

## A finger that moves less than this only taps. In pixels of the game.
const TAP_REACH := 4

var _controls: TouchControls
## Lays out the buttons again with the changed settings.
var _arrange: Callable
## The button below the finger, or an empty name.
var _button := &""
## From the finger to the centre of the button.
var _grip := Vector2.ZERO
var _start := Vector2.ZERO
var _is_dragging := false
## Nothing is stored if another button was in the way.
var _is_changed := false

@onready var _reset: Control = $Reset
@onready var _done: Control = $Done


func open(controls: TouchControls, arrange: Callable) -> void:
	_controls = controls
	_arrange = arrange
	_button = &""
	_is_dragging = false
	_controls.is_editing = true
	# Keys hide them.
	_controls.show()
	show()


func close() -> void:
	if _is_dragging:
		_drop()
	_controls.is_editing = false
	hide()


## The game below gets nothing.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).index == 0:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_grab(touch.position)
		else:
			_drop()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == 0:
		_drag((event as InputEventScreenDrag).position)
	elif event is InputEventKey or event is InputEventJoypadButton:
		if event.is_pressed() and not event.is_echo():
			close()


func _grab(point: Vector2) -> void:
	_start = point
	_is_dragging = false
	_is_changed = false
	_button = _controls.layout().button_at(point)
	if _button:
		_grip = Vector2(_controls.layout().rects[_button].get_center()) - point
	elif _has(_reset, point):
		_controls.settings.reset()
		_arrange.call()
	elif _has(_done, point):
		close()


func _drag(point: Vector2) -> void:
	if _button.is_empty():
		return
	_is_dragging = _is_dragging or point.distance_to(_start) >= TAP_REACH
	if _is_dragging:
		if _controls.layout().move(_button, point + _grip):
			_is_changed = true
		_controls.show_layout()


func _drop() -> void:
	if _button.is_empty():
		return
	if not _is_dragging:
		_is_changed = _controls.layout().resize(_button)
		_controls.show_layout()
	if _is_changed:
		_controls.layout().write_to(_controls.settings, _button)
		_controls.settings.store()
	_button = &""
	_is_dragging = false


func _has(field: Control, point: Vector2) -> bool:
	return Rect2(position + field.position, field.size).has_point(point)
