extends GutTest

var _list: ChoiceList


func before_each() -> void:
	_list = load("res://src/ui/choice_list.tscn").instantiate()
	add_child_autofree(_list)
	_list.open(["Yes", "Maybe"])


func test_frame_fits_the_longest_label() -> void:
	assert_eq(_list.size, Vector2(5 * 8 + 24, 48))


func test_cursor_moves_and_stops_at_the_ends() -> void:
	var expected := {&"pad_up": 0, &"pad_down": 1}
	for action: StringName in expected:
		for i in 2:
			_press(action)
			assert_eq(_list.selected, expected[action])
			assert_eq((_list.get_node("Cursor") as Control).position.y, 12.0 + _list.selected * 16)


func test_opens_at_the_first_label_again() -> void:
	_press(&"pad_down")
	_list.open(["Yes", "No"])
	assert_eq(_list.selected, 0)


func test_ignores_the_pad_while_hidden() -> void:
	_list.hide()
	_press(&"pad_down")
	assert_eq(_list.selected, 0)


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
