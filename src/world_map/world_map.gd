class_name WorldMap
extends CanvasLayer
## The world map. Shows the cities and routes, and where the player is.

signal closed

## In the order in which the player gets there.
@export var places: Array[WorldPlace] = []

@onready var _view: WorldMapView = $View
@onready var _name: Label = $Header/Name


## map is the name of the map file without its folder.
func open(map: String, progress: StoryProgress) -> void:
	var current: WorldPlace = null
	for place in places:
		if map in place.maps:
			current = place
	_name.text = current.name if current else ""
	_view.show_places(places, _count_known(progress), current)
	show()


## Whoever has been to a place knows the ones before too. Old saves remember only the last one.
func _count_known(progress: StoryProgress) -> int:
	for i in range(places.size() - 1, -1, -1):
		if places[i].maps.any(progress.has_visited):
			return i + 1
	return 0


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for action: StringName in [&"button_a", &"button_b", &"button_start", &"button_select"]:
		if Input.is_action_just_pressed_by_event(action, event):
			get_viewport().set_input_as_handled()
			hide()
			closed.emit()
			return
