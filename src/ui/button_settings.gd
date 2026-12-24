class_name ButtonSettings
extends RefCounted
## Which keys and gamepad buttons the player has chosen. A setting of its own and not part of the
## saved game. Every button always has one key and one gamepad button.

## In the order in which the player sees them.
const LABELS: Dictionary[StringName, String] = {
	&"pad_up": "UP",
	&"pad_down": "DOWN",
	&"pad_left": "LEFT",
	&"pad_right": "RIGHT",
	&"button_a": "A",
	&"button_b": "B",
	&"button_l": "L",
	&"button_r": "R",
	&"button_start": "START",
	&"button_select": "SELECT",
}
const KEYS := "keys"
const GAMEPAD := "gamepad"

var _path: String


func _init(path := GameLanguage.DEFAULT_PATH) -> void:
	_path = path


## Uses the buttons of the last time.
func restore() -> void:
	var settings := ConfigFile.new()
	if settings.load(_path) != OK:
		return
	for section: String in [KEYS, GAMEPAD]:
		var codes: Array[int] = []
		for button in LABELS:
			var code: Variant = settings.get_value(section, button, -1)
			if code is int and code >= 0 and code not in codes:
				codes.append(code as int)
		# A file with missing or double buttons would lock the player out.
		if codes.size() == LABELS.size():
			for i in codes.size():
				_set_code(section, LABELS.keys()[i], codes[i])


## Uses the key or gamepad button of the event from now on. If another button has it, the two
## swap. Returns false for other events.
func assign(button: StringName, event: InputEvent) -> bool:
	var section := _section(event)
	if section.is_empty():
		return false
	var code := _code_in(event)
	# Some keyboards on a screen do not tell which key it was.
	if section == KEYS and code == KEY_NONE:
		return false
	for other in LABELS:
		if _code(section, other) == code:
			_set_code(section, other, _code(section, button))
	_set_code(section, button, code)
	_store()
	return true


## Goes back to the buttons of a new game.
func reset() -> void:
	for button in LABELS:
		_release(button)
	InputMap.load_from_project_settings()
	_store()


## The name of the key on the keyboard of the player, in capital letters.
func key_name(button: StringName) -> String:
	var code := _code(KEYS, button) as Key
	if DisplayServer.get_name() != "headless":
		code = DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(code).to_upper()


## Gamepads have different names for their buttons, so they only have numbers.
func gamepad_number(button: StringName) -> int:
	return _code(GAMEPAD, button)


func _section(event: InputEvent) -> String:
	if event is InputEventKey:
		return KEYS
	return GAMEPAD if event is InputEventJoypadButton else ""


func _code_in(event: InputEvent) -> int:
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode
	return (event as InputEventJoypadButton).button_index


func _event_of(section: String, button: StringName) -> InputEvent:
	for event in InputMap.action_get_events(button):
		if _section(event) == section:
			return event
	return null


func _code(section: String, button: StringName) -> int:
	return _code_in(_event_of(section, button))


func _set_code(section: String, button: StringName, code: int) -> void:
	_release(button)
	InputMap.action_erase_event(button, _event_of(section, button))
	var event: InputEvent
	if section == KEYS:
		var key := InputEventKey.new()
		key.physical_keycode = code as Key
		event = key
	else:
		var joypad := InputEventJoypadButton.new()
		joypad.button_index = code as JoyButton
		event = joypad
	# Every keyboard and gamepad.
	event.device = -1
	InputMap.action_add_event(button, event)


## Without this, a button whose key is changed while it is down would stay pressed for ever.
func _release(button: StringName) -> void:
	Input.action_release(button)


func _store() -> void:
	var settings := ConfigFile.new()
	# Other settings in the file stay. There may be no file yet.
	settings.load(_path)
	for section: String in [KEYS, GAMEPAD]:
		for button in LABELS:
			settings.set_value(section, button, _code(section, button))
	settings.save(_path)
