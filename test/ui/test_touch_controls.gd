extends GutTest
## Fingers on the touch buttons, sent through the engine.

const SCENE := "res://src/ui/touch_controls.tscn"
const WINDOW := Vector2i(400, 180)
const PICTURE := Rect2i(80, 10, 240, 160)

var _controls: TouchControls
var _layout := TouchLayout.new(WINDOW, PICTURE)


func before_each() -> void:
	_controls = load(SCENE).instantiate()
	add_child_autofree(_controls)
	_controls.arrange(WINDOW, PICTURE)
	_controls.show()


func after_each() -> void:
	_controls.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	Input.flush_buffered_events()


func test_hidden_without_a_touch_screen() -> void:
	var controls: TouchControls = load(SCENE).instantiate()
	add_child_autofree(controls)
	assert_eq(controls.visible, DisplayServer.is_touchscreen_available())


func test_every_button_presses_its_action() -> void:
	for button in _layout.rects:
		if button == TouchLayout.PAD:
			continue
		_touch(0, _center(button))
		assert_true(Input.is_action_pressed(button), button)
		_lift(0)
		assert_false(Input.is_action_pressed(button), button)


func test_several_buttons_are_held_at_once() -> void:
	_touch(0, _center(TouchLayout.PAD) + Vector2(20, 0))
	_touch(1, _center(&"button_b"))
	assert_true(Input.is_action_pressed(&"pad_right"))
	assert_true(Input.is_action_pressed(&"button_b"))
	_lift(0)
	assert_false(Input.is_action_pressed(&"pad_right"))
	assert_true(Input.is_action_pressed(&"button_b"))


func test_sliding_across_the_pad_changes_the_direction() -> void:
	var center := _center(TouchLayout.PAD)
	_touch(0, center + Vector2(0, -20))
	assert_true(Input.is_action_pressed(&"pad_up"))
	_slide(0, center + Vector2(20, 0))
	assert_false(Input.is_action_pressed(&"pad_up"))
	assert_true(Input.is_action_pressed(&"pad_right"))
	_slide(0, center)
	assert_false(Input.is_action_pressed(&"pad_right"))
	_slide(0, center + Vector2(0, 60))
	assert_true(Input.is_action_pressed(&"pad_down"), "the thumb slipped off")


func test_two_fingers_on_one_button_press_it_once() -> void:
	_touch(0, _center(&"button_a"))
	_touch(1, _center(&"button_a"))
	_lift(0)
	assert_true(Input.is_action_pressed(&"button_a"))
	_lift(1)
	assert_false(Input.is_action_pressed(&"button_a"))


func test_a_key_or_gamepad_hides_the_buttons_and_a_touch_shows_them() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_X
	var joypad := InputEventJoypadButton.new()
	joypad.button_index = JOY_BUTTON_A
	for event: InputEvent in [key, joypad]:
		_touch(0, _center(&"button_b"))
		event.set("pressed", true)
		_send(event)
		assert_false(_controls.visible)
		assert_false(Input.is_action_pressed(&"button_b"), "nothing stays held")
		var release: InputEvent = event.duplicate()
		release.set("pressed", false)
		_send(release)
		_lift(0)
		_touch(0, _center(&"button_l"))
		assert_true(_controls.visible)
		assert_false(Input.is_action_pressed(&"button_l"), "only shows the buttons")
		_lift(0)


func test_other_keys_do_not_hide_the_buttons() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_VOLUMEUP
	key.pressed = true
	_send(key)
	assert_true(_controls.visible)


func test_leaving_the_app_releases_everything() -> void:
	_touch(0, _center(&"button_b"))
	_controls.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed(&"button_b"))


func test_buttons_above_the_picture_let_it_shine_through() -> void:
	assert_eq(_controls.modulate.a, 1.0)
	_controls.arrange(Vector2i(240, 160), Rect2i(0, 0, 240, 160))
	assert_lt(_controls.modulate.a, 1.0)


func _center(button: StringName) -> Vector2:
	return Rect2(_layout.rects[button]).get_center()


func _touch(finger: int, at: Vector2) -> void:
	_send_touch(finger, at, true)


func _lift(finger: int) -> void:
	_send_touch(finger, Vector2.ZERO, false)


func _send_touch(finger: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = _to_window(at)
	event.pressed = pressed
	_send(event)


func _slide(finger: int, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = _to_window(to)
	_send(event)


## The engine sends touches in pixels of the window.
func _to_window(point: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * point


## The buttons answer with events of their own, so there are two rounds.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	Input.flush_buffered_events()
