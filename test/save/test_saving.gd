extends SaveTest
## Saving in the start menu and continuing from the title screen, played with real button presses.

var _main: Main
var _screen: SubViewport


func test_without_a_save_a_new_game_starts() -> void:
	_open_game()
	_press(&"button_start")
	_press(&"button_a")
	assert_not_null(_overworld())
	assert_true(_box().visible, "the friend talks")


func test_saves_and_continues_at_the_same_place() -> void:
	_open_game()
	_press(&"button_start")
	_press(&"button_a")
	_end_intro()
	_player().enter(Vector2i(2, 5), _map().is_blocked, Vector2i.LEFT)
	_map().progress.complete(&"beat_pip")
	_map().inventory.money = 70
	_map().inventory.add(&"scout_letter")
	_map().inventory.add(&"clothes_scarf")
	_map().inventory.toggle(Item.find(&"clothes_scarf") as Cosmetic)
	_choose_save()
	assert_eq(_text(), "The game was saved.")
	_close_text()
	assert_true(_map().can_process())

	_open_game()
	_press(&"button_start")
	assert_null(_overworld(), "the player chooses first")
	_press(&"button_a")
	assert_eq(_map().player_cell(), Vector2i(2, 5))
	assert_eq(_map().player_facing(), Vector2i.LEFT)
	assert_true(_map().progress.is_complete(&"beat_pip"))
	assert_eq(_map().inventory.money, 70)
	assert_eq(_map().inventory.count(&"scout_letter"), 1)
	assert_true((_player().get_node("Clothes") as CanvasItem).visible)
	assert_false(_box().visible)
	_choose_save()
	assert_eq(_text(), "The game was saved.", "no question for the own save")


func test_a_new_game_asks_before_it_replaces_a_save() -> void:
	_file.write(_save("home_town", 9))
	_open_game()
	_press(&"button_start")
	_press(&"pad_down")
	_press(&"button_start")
	_end_intro()
	_choose_save()
	_read_until_the_choice()
	_press(&"button_a")
	assert_false(_box().visible)
	assert_eq(_file.read().progress.day, 9, "NO keeps the save")

	_choose_save()
	_read_until_the_choice()
	_press(&"pad_down")
	_press(&"button_a")
	assert_eq(_text(), "The game was saved.")
	assert_eq(_file.read().progress.day, 1)
	_close_text()
	_choose_save()
	assert_eq(_text(), "The game was saved.", "asks only once")


func test_b_closes_the_choice_on_the_title_screen() -> void:
	_file.write(_save("home_town"))
	_open_game()
	var list: Control = _screen.get_node("TitleScreen/List")
	_press(&"button_start")
	assert_true(list.visible)
	var press_start: Control = _screen.get_node("TitleScreen/PressStart")
	for i in 2:
		assert_false(press_start.visible, "does not blink behind the list")
		(_screen.get_node("TitleScreen/BlinkTimer") as Timer).timeout.emit()
	assert_eq(list.position, list.position.round())
	assert_true(Rect2(0, 64, 240, 96).encloses(list.get_rect()), "below the logo")
	_press(&"button_b")
	assert_false(list.visible)
	assert_null(_overworld())


func test_tells_when_the_game_could_not_be_saved() -> void:
	_file = SaveFile.new("user://no_such_folder/save.json")
	_open_game()
	_press(&"button_start")
	_press(&"button_a")
	_end_intro()
	_choose_save()
	assert_string_contains(_text(), "could not")


func _open_game() -> void:
	if _main:
		_main.free()
	_main = load("res://src/main/main.tscn").instantiate()
	_main.save_file = _file
	_main.language = GameLanguage.new("user://no_such_folder/settings.cfg")
	_main.art = ArtStyle.new("user://no_such_folder/settings.cfg")
	add_child_autofree(_main)
	_screen = _main.get_node("Picture/Screen")


func _end_intro() -> void:
	_read_until_the_choice()
	for i in 2:
		_press(&"pad_down")
	_press(&"button_a")
	assert_false(_box().visible)


func _choose_save() -> void:
	_press(&"button_start")
	simulate(_player(), 1, 0.0, true)
	assert_true((_overworld().get_node("StartMenu") as StartMenu).visible)
	_press(&"pad_down")
	_press(&"button_a")


func _read_until_the_choice() -> void:
	var choices: Control = _box().get_node("Choices")
	for i in 30:
		if not choices.visible:
			_press(&"button_a")
	assert_true(choices.visible)


func _close_text() -> void:
	for i in 10:
		if _box().visible:
			_press(&"button_a")


func _text() -> String:
	assert_true(_box().visible)
	return (_box().get_node("Frame/Text") as Label).text


func _overworld() -> Overworld:
	return _screen.get_child(-1) as Overworld


func _map() -> OverworldMap:
	for child in _overworld().get_children():
		if child is OverworldMap:
			return child
	return null


func _player() -> Player:
	return _map().get_node("Player")


func _box() -> DialogueBox:
	return _map().get_node("DialogueBox")
