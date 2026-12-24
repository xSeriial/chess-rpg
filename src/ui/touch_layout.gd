class_name TouchLayout
extends RefCounted
## Where the touch buttons are, in pixels of the game. Without other settings they stand beside
## the picture and cover its edges only if there is too little space.

## Also stands for the four directions.
const PAD := &"pad"
const PAD_SIZE := 48
const ROUND_SIZE := 24
const FLAT_SIZE := Vector2i(48, 16)
const MARGIN := 8
## The size of the art by button.
const SIZES: Dictionary[StringName, Vector2i] = {
	&"button_l": FLAT_SIZE,
	&"button_r": FLAT_SIZE,
	PAD: Vector2i(PAD_SIZE, PAD_SIZE),
	&"button_a": Vector2i(ROUND_SIZE, ROUND_SIZE),
	&"button_b": Vector2i(ROUND_SIZE, ROUND_SIZE),
	&"button_select": FLAT_SIZE,
	&"button_start": FLAT_SIZE,
}
## Only whole numbers keep the pixels of the art equal.
const MAX_FACTOR := 2
## A thumb does not have to hit the art exactly.
const REACH := 8
## In the middle of the D-pad no direction is pressed.
const PAD_CENTER := 5

## The place of the art by button.
var rects: Dictionary[StringName, Rect2i] = {}
var covers_picture := false

var _window: Rect2i
var _picture: Rect2i


func _init(window: Vector2i, picture: Rect2i, settings: TouchSettings = null) -> void:
	_window = Rect2i(Vector2i.ZERO, window)
	_picture = picture
	_use_first_places(window, picture)
	if settings:
		_use(settings)
	covers_picture = rects.values().any(_picture.intersects)


## Moves the centre of a button as near to a point as the window allows. Returns false and changes
## nothing if another button is in the way.
func move(button: StringName, center: Vector2) -> bool:
	return _place(button, center, factor_of(button))


## Gives a button the next size, and the first one after the largest. Returns false and changes
## nothing if there is too little space.
func resize(button: StringName) -> bool:
	return _place(button, rects[button].get_center(), factor_of(button) % MAX_FACTOR + 1)


func factor_of(button: StringName) -> int:
	return rects[button].size.x / SIZES[button].x


func write_to(settings: TouchSettings, button: StringName) -> void:
	settings.centers[button] = Vector2(rects[button].get_center()) / Vector2(_window.size)
	settings.factors[button] = factor_of(button)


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
	var offset := point - Vector2(rects[PAD].get_center())
	if offset.length() < PAD_CENTER:
		return &""
	if absf(offset.x) > absf(offset.y):
		return &"pad_right" if offset.x > 0 else &"pad_left"
	return &"pad_down" if offset.y > 0 else &"pad_up"


## A changed button that does not fit into this window has its first place there.
func _use(settings: TouchSettings) -> void:
	var first := rects.duplicate()
	var changed := settings.centers.keys()
	while true:
		rects = first.duplicate()
		for button: StringName in changed:
			var center := settings.centers[button] * Vector2(_window.size)
			rects[button] = _rect_at(button, center, settings.factors[button])
		var is_in_the_way := func(button: StringName) -> bool:
			return not _is_free(button, rects[button])
		var index := changed.find_custom(is_in_the_way)
		if index < 0:
			return
		changed.remove_at(index)


func _place(button: StringName, center: Vector2, factor: int) -> bool:
	var rect := _rect_at(button, center, factor)
	if not _is_free(button, rect):
		return false
	rects[button] = rect
	covers_picture = rects.values().any(_picture.intersects)
	return true


## On whole pixels and inside of the window.
func _rect_at(button: StringName, center: Vector2, factor: int) -> Rect2i:
	var size := SIZES[button] * clampi(factor, 1, MAX_FACTOR)
	var corner := Vector2i((center - size / 2.0).round())
	return Rect2i(corner.clamp(Vector2i.ZERO, _window.size - size), size)


## The corners of two round buttons may touch.
func _is_free(button: StringName, rect: Rect2i) -> bool:
	for other in rects:
		if other == button or not rect.intersects(rects[other]):
			continue
		var distance := Vector2(rect.get_center()).distance_to(rects[other].get_center())
		var is_round := SIZES[button].x == ROUND_SIZE and SIZES[other].x == ROUND_SIZE
		if not is_round or distance < (rect.size.x + rects[other].size.x) / 2.0:
			return false
	return true


func _use_first_places(window: Vector2i, picture: Rect2i) -> void:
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
