class_name Overworld
extends Node
## Shows one map at a time and changes it when the player walks through a door.
## The map stands still while the start menu is open.

@export_file("*.tscn") var first_map: String

var _map: OverworldMap

@onready var _fade: Fade = $Fade
@onready var _start_menu: StartMenu = $StartMenu


func _ready() -> void:
	_start_menu.closed.connect(_on_start_menu_closed)
	_show_map(first_map)


func _show_map(path: String) -> void:
	if _map:
		# Leaves the tree at once, so the camera of the next map takes over.
		remove_child(_map)
		_map.queue_free()
	_map = (load(path) as PackedScene).instantiate()
	_map.door_entered.connect(_on_door_entered)
	_map.menu_requested.connect(_on_menu_requested)
	add_child(_map)


func _on_door_entered(door: Door) -> void:
	var target_map := door.target_map
	var target_door := door.target_door
	_map.process_mode = Node.PROCESS_MODE_DISABLED
	_fade.fade_out()
	await _fade.finished
	_show_map(target_map)
	_map.process_mode = Node.PROCESS_MODE_DISABLED
	_map.leave_door(target_door)
	_fade.fade_in()
	await _fade.finished
	_map.process_mode = Node.PROCESS_MODE_INHERIT


func _on_menu_requested() -> void:
	_map.process_mode = Node.PROCESS_MODE_DISABLED
	_start_menu.open()


func _on_start_menu_closed() -> void:
	_map.process_mode = Node.PROCESS_MODE_INHERIT
