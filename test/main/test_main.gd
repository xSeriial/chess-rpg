extends GutTest

const SCENE := "res://src/main/main.tscn"
const WINDOW := Vector2i(400, 180)

var _main: Main
var _screen: SubViewport


func before_each() -> void:
	_main = load(SCENE).instantiate()
	# The real saved game must not matter.
	_main.save_file = SaveFile.new("user://no_save.json")
	_main.language = GameLanguage.new("user://no_such_folder/settings.cfg")
	_main.art = ArtStyle.new("user://no_such_folder/settings.cfg")
	_main.buttons = ButtonSettings.new("user://no_such_folder/settings.cfg")
	_main.touch_settings = TouchSettings.new("user://no_such_folder/settings.cfg")
	add_child_autofree(_main)
	_main.arrange(WINDOW)
	_screen = _main.get_node("Picture/Screen")


func test_is_the_main_scene() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), SCENE)


func test_uses_the_stored_language_on_the_title_screen() -> void:
	const PATH := "user://test_main_settings.cfg"
	GameLanguage.new(PATH).choose("de")
	TranslationServer.set_locale("en")
	var main: Main = load(SCENE).instantiate()
	main.save_file = SaveFile.new("user://no_save.json")
	main.language = GameLanguage.new(PATH)
	main.art = ArtStyle.new(PATH)
	main.buttons = ButtonSettings.new(PATH)
	main.touch_settings = TouchSettings.new(PATH)
	add_child_autofree(main)
	assert_eq(TranslationServer.get_locale(), "de")
	var title: TitleScreen = main.get_node("Picture/Screen/TitleScreen")
	assert_eq(title.language, main.language)
	TranslationServer.set_locale("en")
	DirAccess.remove_absolute(PATH)


func test_uses_the_stored_buttons() -> void:
	const PATH := "user://test_main_settings.cfg"
	var key := InputEventKey.new()
	key.physical_keycode = KEY_K
	ButtonSettings.new(PATH).assign(&"button_a", key)
	InputMap.load_from_project_settings()
	var main: Main = load(SCENE).instantiate()
	main.save_file = SaveFile.new("user://no_save.json")
	main.language = GameLanguage.new(PATH)
	main.art = ArtStyle.new(PATH)
	main.buttons = ButtonSettings.new(PATH)
	main.touch_settings = TouchSettings.new(PATH)
	add_child_autofree(main)
	assert_eq(main.buttons.key_name(&"button_a"), "K")
	InputMap.load_from_project_settings()
	DirAccess.remove_absolute(PATH)


func test_the_picture_has_gba_size_and_crisp_pixels() -> void:
	assert_eq(_screen.size, Vector2i(240, 160))
	assert_eq(
		_screen.canvas_item_default_texture_filter,
		Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	)
	assert_true(_screen.snap_2d_transforms_to_pixel)
	assert_true(_screen.snap_2d_vertices_to_pixel)


func test_uses_the_whole_window_in_whole_steps() -> void:
	assert_eq(Main.pixels_in(Vector2i(960, 640)), Vector2i(240, 160))
	assert_eq(Main.pixels_in(Vector2i(2400, 1080)), Vector2i(400, 180))
	assert_eq(Main.pixels_in(Vector2i(2048, 1536)), Vector2i(256, 192))
	assert_eq(Main.pixels_in(Vector2i(1366, 768)), Vector2i(341, 192))
	assert_eq(Main.pixels_in(Vector2i(200, 100)), Vector2i(240, 160), "too small")


func test_the_picture_is_in_the_middle_on_whole_pixels() -> void:
	var picture: Control = _main.get_node("Picture")
	assert_eq(picture.position, Vector2(80, 10))
	_main.arrange(Vector2i(341, 193))
	assert_eq(picture.position, Vector2(50, 16))


func test_pressing_start_twice_begins_one_game() -> void:
	var title: TitleScreen = _screen.get_node("TitleScreen")
	title.start_pressed.emit(false)
	title.start_pressed.emit(false)
	assert_eq(_screen.get_child_count(), 2, "the title screen is freed later")


func test_touch_starts_the_game_and_opens_the_menu() -> void:
	(_main.get_node("TouchControls") as TouchControls).show()
	_tap(&"button_start")
	_tap(&"button_a")
	var overworld := _screen.get_child(-1) as Overworld
	assert_not_null(overworld)
	await wait_process_frames(2)
	assert_eq(_screen.get_child_count(), 1, "the title screen is gone")
	var map: OverworldMap = overworld.get_child(-1)
	var player: Player = map.get_node("Player")
	var menu: StartMenu = overworld.get_node("StartMenu")
	# The friend talks first. The last choice is to play later.
	var choices: ChoiceList = map.get_node("DialogueBox/Choices")
	assert_true((map.get_node("DialogueBox") as DialogueBox).visible)
	for i in 30:
		if not choices.visible:
			_tap(&"button_a")
	for i in 2:
		_touch(_pad(Vector2.DOWN), true)
		_touch(_pad(Vector2.DOWN), false)
	_tap(&"button_a")
	assert_false(player.is_busy)

	_tap(&"button_start")
	simulate(player, 1, 0.0, true)
	assert_true(menu.visible)
	_tap(&"button_b")
	assert_false(menu.visible)


func test_touch_walks_talks_and_starts_a_battle() -> void:
	(_main.get_node("TouchControls") as TouchControls).show()
	_screen.get_node("TitleScreen").free()
	var overworld: Overworld = load("res://src/overworld/overworld.tscn").instantiate()
	overworld.first_map = "res://src/overworld/maps/test_map.tscn"
	_screen.add_child(overworld)
	var map: OverworldMap = overworld.get_node("TestMap")
	var player: Player = map.get_node("Player")
	var wipe: BattleWipe = overworld.get_node("BattleWipe")

	player.enter(Vector2i(17, 16), map.is_blocked, Vector2i.UP)
	var start := player.position
	_touch(_pad(Vector2.UP), true)
	simulate(player, 4, 0.0, true)
	_touch(_pad(Vector2.UP), false)
	simulate(player, 30, 0.0, true)
	assert_eq(player.position, start + Vector2(0, -16), "one step")

	var choices: Control = map.get_node("DialogueBox/Choices")
	for i in 20:
		if not choices.visible:
			_tap(&"button_a")
	assert_true(choices.visible)
	_tap(&"button_a")
	simulate(wipe, BattleWipe.STEPS * BattleWipe.TICKS_PER_STEP, 0.0, true)
	assert_not_null(overworld.get_child(-1) as ChessBattle)


func test_touch_plays_a_chess_move() -> void:
	(_main.get_node("TouchControls") as TouchControls).show()
	var battle: ChessBattle = load("res://src/chess/battle.tscn").instantiate()
	battle.opponent = ChessOpponent.new()
	battle.opponent.colour = ChessOpponent.Colour.BLACK
	_screen.add_child(battle)
	_tap(&"button_a")
	for i in 2:
		_touch(_pad(Vector2.UP), true)
		_touch(_pad(Vector2.UP), false)
	_tap(&"button_a")
	simulate(battle, BoardView.SLIDE_TICKS, 0.0, true)
	assert_eq(battle.game.board.kind_at(ChessMove.square("e4")), ChessPiece.Kind.PAWN)


func _tap(button: StringName) -> void:
	var at := Rect2(TouchLayout.new(WINDOW, Rect2i(80, 10, 240, 160)).rects[button]).get_center()
	_touch(at, true)
	_touch(at, false)


func _pad(direction: Vector2) -> Vector2:
	var layout := TouchLayout.new(WINDOW, Rect2i(80, 10, 240, 160))
	return Rect2(layout.rects[TouchLayout.PAD]).get_center() + direction * 20


func _touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = get_viewport().get_final_transform() * at
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	Input.flush_buffered_events()
