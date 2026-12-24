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


func test_scrolls_when_there_are_more_labels_than_rows() -> void:
	_list.open(["A", "B", "C", "D"], 2)
	assert_eq(_list.size.y, 48.0)
	_assert_shows("A\nB", 0, false, true)
	_press(&"pad_down")
	_assert_shows("A\nB", 1, false, true)
	_press(&"pad_down")
	_assert_shows("B\nC", 1, true, true)
	_press(&"pad_down")
	_assert_shows("C\nD", 1, true, false)
	_press(&"pad_up")
	_assert_shows("C\nD", 0, true, false)
	_press(&"pad_up")
	_assert_shows("B\nC", 0, true, true)
	_list.open(["Yes", "No"])
	_assert_shows("Yes\nNo", 0, false, false)


func test_tells_which_label_is_selected() -> void:
	watch_signals(_list)
	_press(&"pad_down")
	assert_signal_emitted_with_parameters(_list, "selection_changed", [1])
	_list.open(["Yes", "No"])
	assert_signal_emitted_with_parameters(_list, "selection_changed", [0])


func _assert_shows(labels: String, row: int, has_above: bool, has_below: bool) -> void:
	assert_eq((_list.get_node("Labels") as Label).text, labels)
	assert_eq((_list.get_node("Cursor") as Control).position.y, 12.0 + row * 16)
	assert_eq((_list.get_node("MoreAbove") as Control).visible, has_above, labels)
	assert_eq((_list.get_node("MoreBelow") as Control).visible, has_below, labels)


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
