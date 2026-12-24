extends GutTest

const PICTURE := Vector2i(240, 160)
## 20:9, 16:9 and 4:3 screens in pixels of the game.
const WINDOWS := [Vector2i(400, 180), Vector2i(320, 180), Vector2i(256, 192), Vector2i(240, 160)]


func test_wide_phones_leave_the_picture_free() -> void:
	assert_false(_layout(Vector2i(400, 180)).covers_picture)
	assert_true(_layout(Vector2i(256, 192)).covers_picture)


func test_buttons_stay_in_the_window_and_apart(window: Vector2i = use_parameters(WINDOWS)) -> void:
	var rects := _layout(window).rects
	assert_eq(rects.size(), 7)
	for button in rects:
		assert_true(Rect2i(Vector2i.ZERO, window).encloses(rects[button]), button)
		for other in rects:
			# The corners of A and B may touch, as they are round.
			if other != button and other not in TouchControls.ROUND_BUTTONS:
				assert_false(rects[button].intersects(rects[other]), "%s %s" % [button, other])


func test_never_covers_more_than_the_edge(window: Vector2i = use_parameters(WINDOWS)) -> void:
	var layout := _layout(window)
	var free := Rect2i((window - PICTURE) / 2, PICTURE).grow_individual(-48, 0, -48, 0)
	for button in layout.rects:
		assert_false(layout.rects[button].intersects(free), button)


func test_tablets_have_the_flat_buttons_above_and_below_the_picture() -> void:
	var rects := _layout(Vector2i(256, 192)).rects
	for button in TouchControls.FLAT_BUTTONS:
		assert_false(rects[button].intersects(Rect2i(8, 16, 240, 160)), button)


func test_finds_the_nearest_button_in_reach() -> void:
	var layout := _layout(Vector2i(400, 180))
	for button in layout.rects:
		assert_eq(layout.button_at(layout.rects[button].get_center()), button)
	var a := layout.rects[&"button_a"]
	assert_eq(layout.button_at(Vector2(a.end.x + 7, a.get_center().y)), &"button_a")
	assert_eq(layout.button_at(Vector2(200, 90)), &"")


func test_directions_of_the_pad() -> void:
	var layout := _layout(Vector2i(400, 180))
	var center := Vector2(layout.rects[TouchLayout.PAD].get_center())
	assert_eq(layout.direction_at(center), &"")
	assert_eq(layout.direction_at(center + Vector2(3, -20)), &"pad_up")
	assert_eq(layout.direction_at(center + Vector2(3, 20)), &"pad_down")
	assert_eq(layout.direction_at(center + Vector2(-20, 3)), &"pad_left")
	assert_eq(layout.direction_at(center + Vector2(90, 3)), &"pad_right", "outside of the art")


func _layout(window: Vector2i) -> TouchLayout:
	return TouchLayout.new(window, Rect2i((window - PICTURE) / 2, PICTURE))
