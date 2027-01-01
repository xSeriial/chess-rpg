extends GutTest
## Moving and resizing the touch buttons with a finger, sent through the engine.

const SCENE := "res://src/main/main.tscn"
const PATH := "user://test_touch_settings.cfg"
const WINDOW := Vector2i(400, 180)
const RESET := Vector2(200, 90)
const DONE := Vector2(200, 130)
const A := &"button_a"

var _main: Main
var _controls: TouchControls
var _editor: TouchEditor


func before_each() -> void:
	_delete_file()
	_start()


func after_each() -> void:
	_delete_file()


func test_dragging_moves_a_button_and_the_game_gets_nothing() -> void:
	var before := _rect(A)
	_drag(before.get_center() + Vector2i(3, 3), Vector2(-40, -60))
	assert_eq(_rect(A), Rect2i(before.position + Vector2i(-40, -60), before.size))
	assert_false(Input.is_action_pressed(A))
	_tap(DONE)
	assert_false(_editor.visible)
	_touch(_rect(A).get_center(), true)
	assert_true(Input.is_action_pressed(A), "works at the new place")
	_touch(_rect(A).get_center(), false)


func test_a_tap_gives_the_next_size_that_has_space() -> void:
	_drag(_rect(A).get_center(), Vector2(-60, -50))
	for size: int in [32, 40, 48, 24, 32]:
		_tap(_rect(A).get_center())
		assert_eq(_rect(A).size, Vector2i(size, size))


func test_skips_sizes_without_space() -> void:
	const L := &"button_l"
	const PAD := TouchLayout.PAD
	_main.touch_settings.centers = {PAD: Vector2(0.5, 0.5), L: Vector2(0.5, 0.2)}
	_main.touch_settings.steps = {PAD: 0, L: 0}
	_main.arrange(WINDOW)
	for size: int in [64, 80, 48]:
		_tap(_rect(PAD).get_center())
		assert_eq(_rect(PAD).size.x, size, "96 would touch L")


func test_every_size_has_art_of_its_own_or_is_double() -> void:
	for sheets: Array in [
		[_controls.pads, Vector2i(5, 1), TouchLayout.PAD],
		[_controls.round_buttons, Vector2i(2, 2), A],
		[_controls.flat_buttons, Vector2i(4, 2), &"button_l"],
	]:
		for step in 4:
			var art := Vector2i((sheets[0][step] as Texture2D).get_size()) / (sheets[1] as Vector2i)
			assert_eq(art * (2 if step == 3 else 1), TouchLayout.size_of(sheets[2], step))


func test_layouts_of_the_version_before_keep_their_size() -> void:
	var file := ConfigFile.new()
	file.set_value(TouchSettings.SECTION, A, Vector3(0.7, 0.4, 2))
	file.set_value(TouchSettings.SECTION, &"button_l", Vector3(0.3, 0.2, 1))
	file.save(PATH)
	_main.free()
	_start()
	assert_eq(_rect(A).size, Vector2i(48, 48))
	assert_eq(_rect(&"button_l").size, Vector2i(48, 16))


func test_buttons_stay_in_the_window_and_apart() -> void:
	_drag(_rect(A).get_center(), Vector2(500, 0))
	assert_eq(_rect(A).end.x, WINDOW.x)
	var before := _rect(A)
	_controls.layout().move(A, _rect(TouchLayout.PAD).get_center())
	assert_eq(_rect(A), before, "the pad is in the way")
	for button in TouchLayout.BUTTONS:
		for i in 5:
			_tap(_rect(button).get_center())
			_assert_all_apart()


func test_works_again_after_a_restart_and_in_another_window() -> void:
	_drag(_rect(A).get_center(), Vector2(-40, -60))
	_tap(_rect(A).get_center())
	var rect := _rect(A)
	_main.free()
	_start()
	assert_eq(_rect(A), rect)
	_main.arrange(Vector2i(256, 192))
	_assert_all_apart(Vector2i(256, 192))
	_main.arrange(WINDOW)
	assert_eq(_rect(A), rect)


func test_a_moved_button_keeps_its_place_in_other_windows() -> void:
	const L := &"button_l"
	_main.arrange(Vector2i(480, 190))
	_drag(_rect(L).get_center(), Vector2(60, 30))
	var place := Vector2(_rect(L).get_center()) / Vector2(480, 190)
	for window: Vector2i in [Vector2i(355, 160), Vector2i(400, 180), Vector2i(256, 192)]:
		_main.arrange(window)
		_assert_all_apart(window)
		var center := Vector2(_rect(L).get_center())
		assert_lt(center.distance_to(place * Vector2(window)), 2.0, str(window))


func test_a_button_without_space_does_not_move_the_others() -> void:
	var settings := _main.touch_settings
	settings.centers = {&"button_l": Vector2(0.5, 0.5), A: Vector2(0.1, 0.65)}
	settings.steps = {&"button_l": 3, A: 0}
	var first := TouchLayout.new(WINDOW, Rect2i(80, 10, 240, 160)).rects
	_main.arrange(WINDOW)
	assert_eq(_rect(&"button_l"), Rect2i(152, 74, 96, 32))
	assert_eq(_rect(A), first[A], "the pad is there")


func test_a_refused_change_is_not_stored() -> void:
	_put_b_next_to_a()
	_tap(_rect(A).get_center())
	assert_eq(_rect(A).size, Vector2i(24, 24), "B is too near")
	assert_false(FileAccess.file_exists(PATH))
	_drag(_rect(A).get_center(), Vector2(-40, -60))
	assert_eq(_main.touch_settings.centers.keys(), [&"button_b", A])


func test_a_key_during_a_drag_keeps_the_change() -> void:
	_touch(_rect(A).get_center(), true)
	var event := InputEventScreenDrag.new()
	event.position = _rect(A).get_center() + Vector2i(-40, -60)
	_send(event)
	_editor.close()
	assert_eq(_main.touch_settings.centers.keys(), [A])


func test_reset_brings_back_the_first_layout() -> void:
	var first := _controls.layout().rects.duplicate()
	_drag(_rect(A).get_center(), Vector2(-40, -60))
	assert_ne(_controls.layout().rects, first)
	_tap(RESET)
	assert_eq(_controls.layout().rects, first)
	assert_true(_editor.visible)
	_main.free()
	_start()
	assert_eq(_controls.layout().rects, first)


func test_shows_the_buttons_that_a_key_has_hidden() -> void:
	_editor.close()
	_controls.hide()
	_editor.open(_controls, _main.arrange.bind(WINDOW))
	assert_true(_controls.visible)


func test_ignores_broken_settings() -> void:
	var first := _controls.layout().rects.duplicate()
	for value: Variant in ["x", 3, Vector3(NAN, 0, 1), Vector3(INF, 0, 1)]:
		var file := ConfigFile.new()
		file.set_value(TouchSettings.SECTION, A, value)
		file.save(PATH)
		_main.free()
		_start()
		assert_eq(_controls.layout().rects, first, str(value))


func test_a_key_goes_back() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	assert_false(_editor.visible)


func test_the_menu_leads_to_it_only_with_a_touch_screen() -> void:
	_editor.close()
	(_main.get_node("Picture/Screen/TitleScreen") as TitleScreen).start_pressed.emit(false)
	var overworld := _main.get_node("Picture/Screen").get_child(-1) as Overworld
	var screen: ButtonScreen = overworld.get_node("ButtonScreen")
	# As if the menu was open.
	overworld.get_child(-1).process_mode = Node.PROCESS_MODE_DISABLED
	screen.has_touch = false
	screen.open(_main.buttons)
	assert_does_not_have(screen._labels(), ButtonScreen.TOUCH)
	screen.has_touch = true
	screen.open(_main.buttons)
	screen._list.select(ButtonSettings.LABELS.size() + 1)
	_tap(_rect(A).get_center())
	assert_true(_editor.visible)
	_tap(DONE)
	assert_true(screen.visible, "back in the menu")


func _put_b_next_to_a() -> void:
	var center := Vector2(_rect(A).get_center() - Vector2i(25, 0))
	_main.touch_settings.centers = {&"button_b": center / Vector2(WINDOW)}
	_main.touch_settings.steps = {&"button_b": 0}
	_main.arrange(WINDOW)


func _start() -> void:
	_main = load(SCENE).instantiate()
	_main.save_file = SaveFile.new("user://no_save.json")
	_main.language = GameLanguage.new("user://no_such_folder/settings.cfg")
	_main.art = ArtStyle.new("user://no_such_folder/settings.cfg")
	_main.buttons = ButtonSettings.new("user://no_such_folder/settings.cfg")
	_main.touch_settings = TouchSettings.new(PATH)
	add_child_autofree(_main)
	_main.arrange(WINDOW)
	_controls = _main.get_node("TouchControls")
	_controls.show()
	_editor = _main.get_node("TouchEditor")
	_editor.open(_controls, _main.arrange.bind(WINDOW))


func _rect(button: StringName) -> Rect2i:
	return _controls.layout().rects[button]


func _assert_all_apart(window := WINDOW) -> void:
	var rects := _controls.layout().rects
	for button in rects:
		assert_true(Rect2i(Vector2i.ZERO, window).encloses(rects[button]), button)
		for other in rects:
			var is_round := button in TouchControls.ROUND_BUTTONS
			if other != button and not (is_round and other in TouchControls.ROUND_BUTTONS):
				assert_false(rects[button].intersects(rects[other]), "%s %s" % [button, other])


func _tap(point: Vector2) -> void:
	_touch(point, true)
	_touch(point, false)


func _drag(from: Vector2, way: Vector2) -> void:
	_touch(from, true)
	var event := InputEventScreenDrag.new()
	event.position = from + way
	_send(event)
	_touch(from + way, false)


func _touch(point: Vector2, is_pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = is_pressed
	_send(event)


## Positions in the window are scaled to the pixels of the game.
func _send(event: InputEvent) -> void:
	event.set("position", get_viewport().get_final_transform() * (event.get("position") as Vector2))
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	Input.flush_buffered_events()


func _delete_file() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
