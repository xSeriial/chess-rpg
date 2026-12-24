extends GutTest
## Picking keys and gamepad buttons, with real button presses.

const PATH := "user://test_buttons.cfg"

var _overworld: Overworld
var _screen: ButtonScreen
var _settings: ButtonSettings


func before_each() -> void:
	_delete_file()
	_settings = ButtonSettings.new(PATH)
	_overworld = load("res://src/overworld/overworld.tscn").instantiate()
	_overworld.first_map = "res://src/overworld/maps/test_map.tscn"
	_overworld.buttons = _settings
	add_child_autofree(_overworld)
	_screen = _overworld.get_node("ButtonScreen")


func after_each() -> void:
	InputMap.load_from_project_settings()
	_delete_file()


func test_shows_every_button_and_leads_back_to_the_menu() -> void:
	_open()
	var labels := _screen._labels()
	assert_eq(labels.size(), 11)
	assert_eq(labels[4], "A       X           PAD 0")
	for action: StringName in [&"button_b", &"button_start"]:
		_press(action)
		assert_false(_screen.visible)
		var menu: StartMenu = _overworld.get_node("StartMenu")
		assert_true(menu.visible)
		for i in 2:
			_press(&"pad_down")
		_press(&"button_a")
		assert_true(_screen.visible)


func test_the_next_key_is_the_new_one() -> void:
	_open()
	_select(&"button_a")
	assert_string_contains(_description(), "button for A?")
	_send(_key(KEY_K))
	assert_false(_description().contains("button for A?"))
	assert_eq(_settings.key_name(&"button_a"), "K")
	assert_true(InputMap.event_is_action(_key(KEY_K), &"button_a"))
	assert_false(InputMap.event_is_action(_key(KEY_X), &"button_a"))
	assert_true(_screen.visible)
	assert_string_contains((_screen.get_node("List/Labels") as Label).text, "K ")


func test_the_next_gamepad_button_is_the_new_one() -> void:
	_open()
	_select(&"button_l")
	_send(_joypad(JOY_BUTTON_X))
	assert_eq(_settings.gamepad_number(&"button_l"), JOY_BUTTON_X)
	assert_eq(_settings.key_name(&"button_l"), "A", "the key stays")


func test_a_button_that_is_in_use_swaps() -> void:
	_open()
	_select(&"button_a")
	_send(_key(KEY_Z))
	assert_eq(_settings.key_name(&"button_a"), "Z")
	assert_eq(_settings.key_name(&"button_b"), "X")
	assert_true(_screen.visible, "Z was not B any more")
	_select(&"button_a")
	_send(_key(KEY_Z))
	assert_eq(_settings.key_name(&"button_a"), "Z", "the same again")


func test_escape_and_touch_buttons_cancel() -> void:
	_open()
	_select(&"button_a")
	_send(_key(KEY_ESCAPE))
	assert_eq(_settings.key_name(&"button_a"), "X")
	_select(&"button_a")
	_send(_key(KEY_NONE))
	assert_eq(_settings.key_name(&"button_a"), "X", "an unknown key")
	_select(&"button_a")
	_press(&"button_b")
	assert_eq(_settings.key_name(&"button_a"), "X")
	assert_true(_screen.visible)
	_press(&"button_b")
	assert_false(_screen.visible)


func test_works_again_after_a_restart_and_can_be_reset() -> void:
	_settings.assign(&"button_a", _key(KEY_K))
	_settings.assign(&"button_b", _joypad(JOY_BUTTON_X))
	InputMap.load_from_project_settings()
	ButtonSettings.new(PATH).restore()
	assert_eq(_settings.key_name(&"button_a"), "K")
	assert_eq(_settings.gamepad_number(&"button_b"), JOY_BUTTON_X)
	assert_eq(InputMap.action_get_events(&"pad_up").size(), 3, "the stick stays")

	_open()
	_screen._list.select(ButtonSettings.LABELS.size())
	_press(&"button_a")
	assert_eq(_settings.key_name(&"button_a"), "X")
	assert_eq(_settings.gamepad_number(&"button_b"), JOY_BUTTON_B)
	ButtonSettings.new(PATH).restore()
	assert_eq(_settings.key_name(&"button_a"), "X", "also after a restart")


## The key that confirms is still down when it loses its button.
func test_the_first_keys_work_right_after_a_reset(
	is_restart: bool = use_parameters([false, true])
) -> void:
	_settings.assign(&"button_a", _key(KEY_K))
	if is_restart:
		InputMap.load_from_project_settings()
		_settings.restore()
	_open()
	_screen._list.select(ButtonSettings.LABELS.size())
	_send(_key(KEY_K))
	assert_false(Input.is_action_pressed(&"button_a"))
	assert_eq(_settings.key_name(&"button_a"), "X")
	_screen._list.select(0)
	_send(_key(KEY_X))
	assert_eq(_screen._waiting, &"pad_up", "A confirms")


func test_a_changed_key_is_not_stuck() -> void:
	_open()
	_screen._list.select(ButtonSettings.LABELS.keys().find(&"button_a"))
	var old := _key(KEY_X)
	old.pressed = true
	Input.parse_input_event(old)
	Input.flush_buffered_events()
	_send(_key(KEY_K))
	assert_false(Input.is_action_pressed(&"button_a"))
	_send(_key(KEY_K))
	assert_eq(_screen._waiting, &"button_a", "the new key confirms")


func test_ignores_a_broken_file() -> void:
	for value: Variant in ["x", -3, KEY_Z]:
		var file := ConfigFile.new()
		for button in ButtonSettings.LABELS:
			file.set_value(ButtonSettings.KEYS, button, value)
		file.save(PATH)
		_settings.restore()
		assert_eq(_settings.key_name(&"button_a"), "X", str(value))


func test_the_language_stays_in_the_same_file() -> void:
	var file := ConfigFile.new()
	file.set_value(GameLanguage.SECTION, GameLanguage.KEY, "de")
	file.save(PATH)
	_settings.assign(&"button_a", _key(KEY_K))
	file = ConfigFile.new()
	file.load(PATH)
	assert_eq(file.get_value(GameLanguage.SECTION, GameLanguage.KEY), "de")


func test_every_line_fits_in_every_language() -> void:
	_open()
	for code: String in GameLanguage.NAMES:
		TranslationServer.set_locale(code)
		for label in ButtonSettings.LABELS.values():
			assert_lt(tr(label).length(), ButtonScreen.LABEL_COLUMNS, tr(label))
			for line in tr(_screen.press_text).format({"button": tr(label)}).split("\n"):
				assert_lte(line.length(), TextPager.COLUMNS, line)
	TranslationServer.set_locale("en")


func _open() -> void:
	_press(&"button_start")
	simulate(_overworld.get_node("TestMap/Player"), 1, 0.0)
	for i in 2:
		_press(&"pad_down")
	_press(&"button_a")
	assert_true(_screen.visible)


## Moves the cursor to a button and waits for its new key.
func _select(button: StringName) -> void:
	_screen._list.select(ButtonSettings.LABELS.keys().find(button))
	_press(&"button_a")


func _description() -> String:
	return (_screen.get_node("Description/Text") as Label).text.replace("\n", " ")


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


func _joypad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return event


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	_send(event)


func _send(event: InputEvent) -> void:
	for pressed: bool in [true, false]:
		var copy: InputEvent = event.duplicate()
		copy.set("pressed", pressed)
		Input.parse_input_event(copy)
		Input.flush_buffered_events()


func _delete_file() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
