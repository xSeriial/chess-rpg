class_name WorldMapView
extends Node2D
## Draws the places and a blinking marker, which stands in the middle of the current place.

const TILE := Vector2i(16, 16)
## How long the marker is shown and hidden, in GBA frames.
const BLINK_TICKS := 24

## Columns as in WorldPlace.Look. The second row is for unknown places.
@export var icons: Texture2D
@export var marker: Texture2D

var _places: Array[WorldPlace] = []
var _known := 0
var _current: WorldPlace
var _ticks := 0


## The first places are known, and the others are grey. current may be null.
func show_places(places: Array[WorldPlace], known: int, current: WorldPlace) -> void:
	_places = places
	_known = known
	_current = current
	_ticks = 0
	queue_redraw()


func is_marker_shown() -> bool:
	return _current != null and _ticks / BLINK_TICKS % 2 == 0


func marker_cell() -> Vector2i:
	return _current.cells[_current.cells.size() / 2]


func _physics_process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	_ticks += 1
	if _ticks % BLINK_TICKS == 0:
		queue_redraw()


func _draw() -> void:
	for i in _places.size():
		var frame := Vector2i(_places[i].look, 0 if i < _known else 1)
		for cell in _places[i].cells:
			draw_texture_rect_region(icons, Rect2i(cell * TILE, TILE), Rect2i(frame * TILE, TILE))
	if is_marker_shown():
		draw_texture(marker, marker_cell() * TILE)
