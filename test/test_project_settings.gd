extends GutTest
## The project must render like a GBA and be playable with GBA buttons only.

const BUTTONS: Array[String] = [
	"pad_up",
	"pad_down",
	"pad_left",
	"pad_right",
	"button_a",
	"button_b",
	"button_l",
	"button_r",
	"button_start",
	"button_select",
]


func test_viewport_has_gba_size() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 240)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 160)


func test_scaling_keeps_pixels_crisp() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "viewport")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "keep")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer")
	assert_eq(
		ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"),
		Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	)
	assert_true(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel"))
	assert_true(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel"))


func test_outside_of_a_map_is_black() -> void:
	var setting := "rendering/environment/defaults/default_clear_color"
	assert_eq(ProjectSettings.get_setting(setting), Color.BLACK)


func test_renderer_runs_on_every_platform() -> void:
	for setting in ["rendering_method", "rendering_method.mobile"]:
		assert_eq(ProjectSettings.get_setting("rendering/renderer/" + setting), "gl_compatibility")


func test_every_button_works_with_keyboard_and_gamepad() -> void:
	for button in BUTTONS:
		assert_true(InputMap.has_action(button), button)
		var events := InputMap.action_get_events(button)
		assert_true(events.any(func(e: InputEvent) -> bool: return e is InputEventKey), button)
		assert_true(
			events.any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton), button
		)
