class_name TouchLayout
extends RefCounted
## Where the touch buttons are, in pixels of the game. They stand beside the picture and
## cover its edges only if there is too little space.

## Also stands for the four directions.
const PAD := &"pad"
const PAD_SIZE := 48
const ROUND_SIZE := 24
const FLAT_SIZE := Vector2i(48, 16)
const MARGIN := 8
## A thumb does not have to hit the art exactly.
const REACH := 8
## In the middle of the D-pad no direction is pressed.
const PAD_CENTER := 5

## The place of the art by button.
var rects: Dictionary[StringName, Rect2i] = {}
var covers_picture := false


func _init(window: Vector2i, picture: Rect2i) -> void:
	# Both sides are as wide as the D-pad and in the middle of the free space.
	var left := maxi(0, (picture.position.x - PAD_SIZE) / 2)
	var right := window.x - PAD_SIZE - left
	# Without enough space at the sides, the space above and below the picture counts.
	var top := MARGIN if picture.position.x >= PAD_SIZE else 0
	var bottom := window.y - top - FLAT_SIZE.y
	var middle := bottom - 2 * REACH - PAD_SIZE
	rects[&"button_l"] = Rect2i(Vector2i(left, top), FLAT_SIZE)
	rects[&"button_r"] = Rect2i(Vector2i(right, top), FLAT_SIZE)
	rects[PAD] = Rect2i(left, middle, PAD_SIZE, PAD_SIZE)
	rects[&"button_a"] = Rect2i(right + ROUND_SIZE, middle + 4, ROUND_SIZE, ROUND_SIZE)
	rects[&"button_b"] = Rect2i(right, middle + 20, ROUND_SIZE, ROUND_SIZE)
	rects[&"button_select"] = Rect2i(Vector2i(left, bottom), FLAT_SIZE)
	rects[&"button_start"] = Rect2i(Vector2i(right, bottom), FLAT_SIZE)
	covers_picture = rects.values().any(picture.intersects)


## The nearest button in reach, or an empty name.
func button_at(point: Vector2) -> StringName:
	var found := &""
	var best := INF
	for button in rects:
		var rect := Rect2(rects[button])
		var distance := rect.get_center().distance_squared_to(point)
		if rect.grow(REACH).has_point(point) and distance < best:
			found = button
			best = distance
	return found


## The direction a thumb on the D-pad presses, or an empty name. It may have left the D-pad.
func direction_at(point: Vector2) -> StringName:
	var offset := point - Rect2(rects[PAD]).get_center()
	if offset.length() < PAD_CENTER:
		return &""
	if absf(offset.x) > absf(offset.y):
		return &"pad_right" if offset.x > 0 else &"pad_left"
	return &"pad_down" if offset.y > 0 else &"pad_up"
