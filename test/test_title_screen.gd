extends GutTest

const SCENE := "res://src/ui/title_screen.tscn"
const SETTINGS := "user://test_title_settings.cfg"


func after_each() -> void:
	TranslationServer.set_locale("en")
	ArtStyle.new(SETTINGS).choose(ArtStyle.NORMAL)
	DirAccess.remove_absolute(SETTINGS)


func test_press_start_blinks() -> void:
	var screen: TitleScreen = load(SCENE).instantiate()
	add_child_autofree(screen)
	var label: Label = screen.get_node("PressStart")
	var timer: Timer = screen.get_node("BlinkTimer")
	assert_true(label.visible)
	timer.timeout.emit()
	assert_false(label.visible)
	timer.timeout.emit()
	assert_true(label.visible)


func test_the_menu_starts_a_new_game() -> void:
	var screen := _open(false)
	assert_eq(_labels(screen), "NEW GAME\nLANGUAGE\nART")
	_press(&"button_a")
	assert_signal_emitted_with_parameters(screen, "start_pressed", [false])
	_press(&"button_a")
	assert_signal_emit_count(screen, "start_pressed", 1, "only once")


func test_the_menu_continues_a_saved_game() -> void:
	var screen := _open(true)
	assert_eq(_labels(screen), "CONTINUE\nNEW GAME\nLANGUAGE\nART")
	_press(&"button_start")
	assert_signal_emitted_with_parameters(screen, "start_pressed", [true])


func test_the_menu_changes_the_language() -> void:
	var screen := _open(true)
	var list: ChoiceList = screen.get_node("List")
	list.select(2)
	_press(&"button_a")
	assert_eq(_labels(screen), "ENGLISH\nDEUTSCH\nESPAÑOL")
	list.select(1)
	_press(&"button_a")
	assert_eq(_labels(screen), "WEITER\nNEUES SPIEL\nSPRACHE\nGRAFIK")
	assert_eq(list.selected, 2, "stays on the language")
	assert_eq(screen.tr("PRESS START"), "START DRÜCKEN")
	_press(&"button_a")
	assert_eq(list.selected, 1, "the current language")
	assert_signal_not_emitted(screen, "start_pressed")


func test_the_menu_changes_the_art() -> void:
	var screen := _open(false)
	var list: ChoiceList = screen.get_node("List")
	list.select(2)
	_press(&"button_a")
	assert_eq(_labels(screen), "CLASSIC\nAI DRAFTS")
	assert_eq(list.selected, 0, "the art at first")
	list.select(1)
	_press(&"button_a")
	assert_eq(screen.art.current(), ArtStyle.DRAFTS)
	assert_eq(list.selected, 2, "stays on the art")
	_press(&"button_a")
	assert_eq(list.selected, 1, "the current art")
	_press(&"button_b")
	assert_eq(list.selected, 2)
	assert_signal_not_emitted(screen, "start_pressed")


func test_b_leaves_the_languages_and_the_menu() -> void:
	var screen := _open(false)
	var list: ChoiceList = screen.get_node("List")
	list.select(1)
	_press(&"button_a")
	list.select(2)
	_press(&"button_b")
	assert_eq(_labels(screen), "NEW GAME\nLANGUAGE\nART", "nothing changed")
	_press(&"button_b")
	assert_false(list.visible)


func test_the_menu_is_below_the_logo_on_whole_pixels() -> void:
	for has_save: bool in [true, false]:
		var screen := _open(has_save)
		var list: ChoiceList = screen.get_node("List")
		var logo: Control = screen.get_node("Logo")
		assert_gte(list.position.y, logo.position.y + logo.size.y)
		assert_lte(list.position.y + list.size.y, 160.0)
		assert_eq(list.position, list.position.floor())


func test_uses_the_pixel_font() -> void:
	var screen: TitleScreen = load(SCENE).instantiate()
	add_child_autofree(screen)
	var label: Label = screen.get_node("PressStart")
	assert_eq(label.get_theme_font("font").resource_path, "res://assets/fonts/press_start_2p.ttf")
	assert_eq(label.get_theme_font_size("font_size"), 8)


func test_web_updates_reload_the_page_only_on_the_title_screen() -> void:
	var main: Main = load("res://src/main/main.tscn").instantiate()
	main.language = GameLanguage.new(SETTINGS)
	main.art = ArtStyle.new(SETTINGS)
	add_child_autofree(main)
	var updates := main.find_children("*", "WebUpdate", true, false)
	assert_eq(updates.size(), 1)
	assert_true(main.get_node("Picture/Screen/TitleScreen").is_ancestor_of(updates[0]))


## The title screen with an open menu.
func _open(has_save: bool) -> TitleScreen:
	var screen: TitleScreen = load(SCENE).instantiate()
	screen.has_save = has_save
	screen.language = GameLanguage.new(SETTINGS)
	screen.art = ArtStyle.new(SETTINGS)
	add_child_autofree(screen)
	watch_signals(screen)
	_press(&"button_start")
	return screen


func _labels(screen: TitleScreen) -> String:
	return (screen.get_node("List/Labels") as Label).text


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
