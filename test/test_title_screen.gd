extends GutTest

const SCENE := "res://src/ui/title_screen.tscn"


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


func test_start_begins_the_game() -> void:
	var screen: TitleScreen = load(SCENE).instantiate()
	add_child_autofree(screen)
	watch_signals(screen)
	var event := InputEventAction.new()
	event.action = &"button_start"
	event.pressed = true
	screen._unhandled_input(event)
	assert_signal_emit_count(screen, "start_pressed", 1)


func test_uses_the_pixel_font() -> void:
	var screen: TitleScreen = load(SCENE).instantiate()
	add_child_autofree(screen)
	var label: Label = screen.get_node("PressStart")
	assert_eq(label.get_theme_font("font").resource_path, "res://assets/fonts/press_start_2p.ttf")
	assert_eq(label.get_theme_font_size("font_size"), 8)


func test_web_updates_reload_the_page_only_on_the_title_screen() -> void:
	var main: Main = load("res://src/main/main.tscn").instantiate()
	add_child_autofree(main)
	var updates := main.find_children("*", "WebUpdate", true, false)
	assert_eq(updates.size(), 1)
	assert_true(main.get_node("Picture/Screen/TitleScreen").is_ancestor_of(updates[0]))
