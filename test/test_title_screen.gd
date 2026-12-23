extends GutTest

const SCENE := "res://src/ui/title_screen.tscn"


func test_is_the_main_scene() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), SCENE)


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


func test_start_opens_the_overworld() -> void:
	var screen: TitleScreen = load(SCENE).instantiate()
	add_child_autofree(screen)
	var event := InputEventAction.new()
	event.action = &"button_start"
	event.pressed = true
	screen._unhandled_input(event)
	await wait_process_frames(2)
	var overworld := get_tree().current_scene as Overworld
	assert_not_null(overworld)
	if overworld:
		get_tree().unload_current_scene()
		await wait_process_frames(2)


func test_uses_the_pixel_font() -> void:
	var screen: TitleScreen = load(SCENE).instantiate()
	add_child_autofree(screen)
	var label: Label = screen.get_node("PressStart")
	assert_eq(label.get_theme_font("font").resource_path, "res://assets/fonts/press_start_2p.ttf")
	assert_eq(label.get_theme_font_size("font_size"), 8)
