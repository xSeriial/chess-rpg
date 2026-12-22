extends GutTest

const TICKS := DialogueBox.TICKS_PER_LETTER

var _box: DialogueBox
var _text: Label
var _arrow: Control
var _choices: Control
var _cursor: Control


func before_each() -> void:
	_box = load("res://src/dialogue/dialogue_box.tscn").instantiate()
	add_child_autofree(_box)
	_text = _box.get_node("Frame/Text")
	_arrow = _box.get_node("Frame/Arrow")
	_choices = _box.get_node("Choices")
	_cursor = _box.get_node("Choices/Cursor")
	watch_signals(_box)


func test_is_hidden_until_it_opens() -> void:
	assert_false(_box.visible)
	_press(&"button_a")
	assert_signal_not_emitted(_box, "finished")
	_box.open(_dialogue(["Hi"]))
	assert_true(_box.visible)


func test_box_is_at_the_bottom_and_fits_two_full_lines() -> void:
	var frame: Control = _box.get_node("Frame")
	assert_eq(frame.get_rect(), Rect2(0, 112, 240, 48))
	var line := "M".repeat(TextPager.COLUMNS)
	_box.open(_dialogue([line + "\n" + line]))
	_press(&"button_a")
	assert_eq(_text.get_line_count(), TextPager.ROWS)
	assert_eq(_text.get_minimum_size(), Vector2(208, 24))
	assert_true(Rect2(Vector2(8, 8), frame.size - Vector2(16, 16)).encloses(_text.get_rect()))


func test_letters_appear_one_by_one() -> void:
	_box.open(_dialogue(["Chess"]))
	assert_eq(_text.visible_characters, 0)
	simulate(_box, TICKS, 0.0, true)
	assert_eq(_text.visible_characters, 1)
	simulate(_box, TICKS, 0.0, true)
	assert_eq(_text.visible_characters, 2)
	assert_false(_arrow.visible)
	simulate(_box, TICKS * 3, 0.0, true)
	assert_eq(_text.visible_ratio, 1.0)
	assert_true(_arrow.visible)


func test_a_completes_the_page_then_advances_then_closes() -> void:
	_box.open(_dialogue(["First", "Second"]))
	_press(&"button_a")
	assert_eq(_text.visible_ratio, 1.0)
	assert_eq(_text.text, "First")
	assert_true(_arrow.visible)
	_press(&"button_a")
	assert_eq(_text.text, "Second")
	assert_eq(_text.visible_characters, 0)
	assert_false(_arrow.visible)
	_press(&"button_a")
	assert_signal_not_emitted(_box, "finished")
	_press(&"button_a")
	assert_false(_box.visible)
	assert_signal_emit_count(_box, "finished", 1)


func test_choices_appear_after_the_last_page() -> void:
	_box.open(_dialogue(["First", "Play?"], ["Yes", "No"]))
	_press(&"button_a")
	assert_false(_choices.visible)
	_press(&"button_a")
	assert_false(_choices.visible)
	_press(&"button_a")
	assert_true(_choices.visible)
	assert_false(_arrow.visible)


func test_choices_sit_above_the_text_box_on_the_right() -> void:
	_box.open(_dialogue(["Play?"], ["Yes", "No"]))
	_press(&"button_a")
	assert_eq(_choices.get_rect(), Rect2(192, 64, 48, 48))


func test_the_largest_allowed_choices_fit_on_the_screen() -> void:
	var labels: Array[String] = []
	labels.resize(6)
	labels.fill("M".repeat(27))
	_box.open(_dialogue(["Which?"], labels))
	_press(&"button_a")
	assert_eq(_choices.get_rect(), Rect2(0, 0, 240, 112))


func test_cursor_moves_and_stops_at_the_ends() -> void:
	_box.open(_dialogue(["Play?"], ["Yes", "No"]))
	_press(&"button_a")
	var top := _cursor.position.y
	_press(&"pad_up")
	assert_eq(_cursor.position.y, top)
	_press(&"pad_down")
	assert_eq(_cursor.position.y, top + 16)
	_press(&"pad_down")
	assert_eq(_cursor.position.y, top + 16)
	_press(&"pad_up")
	assert_eq(_cursor.position.y, top)


func test_a_picks_the_selected_choice() -> void:
	var dialogue := _dialogue(["Play?"], ["Yes", "No"])
	_box.open(dialogue)
	_press(&"button_a")
	_press(&"pad_down")
	_press(&"button_a")
	assert_signal_emitted_with_parameters(_box, "chosen", [dialogue.choices[1]])
	assert_signal_emit_count(_box, "finished", 1)
	assert_false(_box.visible)


func test_a_choice_can_lead_to_another_dialogue() -> void:
	var dialogue := _dialogue(["Play?"], ["Yes", "No"])
	dialogue.choices[0].next = _dialogue(["Good luck!"])
	_box.open(dialogue)
	_press(&"button_a")
	_press(&"button_a")
	assert_true(_box.visible)
	assert_false(_choices.visible)
	assert_eq(_text.text, "Good luck!")
	assert_signal_not_emitted(_box, "finished")


func test_a_dialogue_opened_by_the_chosen_signal_stays_open() -> void:
	var answer := _dialogue(["Correct!"])
	_box.chosen.connect(func(_choice: DialogueChoice) -> void: _box.open(answer))
	_box.open(_dialogue(["2 + 2?"], ["4"]))
	_press(&"button_a")
	_press(&"button_a")
	assert_true(_box.visible)
	assert_eq(_text.text, "Correct!")
	assert_signal_not_emitted(_box, "finished")
	_press(&"button_a")
	_press(&"button_a")
	assert_signal_emit_count(_box, "finished", 1)


func test_empty_dialogue_closes_at_once() -> void:
	_box.open(_dialogue([]))
	assert_false(_box.visible)
	assert_signal_emit_count(_box, "finished", 1)


func _dialogue(pages: Array[String], labels: Array[String] = []) -> Dialogue:
	var dialogue := Dialogue.new()
	dialogue.pages = pages
	for label in labels:
		var choice := DialogueChoice.new()
		choice.label = label
		dialogue.choices.append(choice)
	return dialogue


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
