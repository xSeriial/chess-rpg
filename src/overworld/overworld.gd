class_name Overworld
extends Node
## Shows one map at a time and changes it when the player walks through a door.
## The map stands still while the start menu is open or a chess battle covers it.

const BATTLE: PackedScene = preload("res://src/chess/battle.tscn")

@export_file("*.tscn") var first_map: String

var _map: OverworldMap
var _progress := StoryProgress.new()

@onready var _fade: Fade = $Fade
@onready var _wipe: BattleWipe = $BattleWipe
@onready var _start_menu: StartMenu = $StartMenu


func _ready() -> void:
	_start_menu.closed.connect(_on_start_menu_closed)
	_show_map(first_map)
	_map.start_intro()


func _show_map(path: String) -> void:
	if _map:
		# Leaves the tree at once, so the camera of the next map takes over.
		remove_child(_map)
		_map.queue_free()
	_map = (load(path) as PackedScene).instantiate()
	_map.progress = _progress
	_map.door_entered.connect(_on_door_entered)
	_map.menu_requested.connect(_on_menu_requested)
	_map.battle_requested.connect(_on_battle_requested)
	_map.sleep_requested.connect(_on_sleep_requested)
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


func _on_battle_requested(choice: DialogueChoice) -> void:
	_map.process_mode = Node.PROCESS_MODE_DISABLED
	_wipe.cover()
	await _wipe.finished
	var battle: ChessBattle = BATTLE.instantiate()
	battle.opponent = choice.opponent
	battle.finished.connect(_on_battle_finished.bind(battle, choice))
	battle.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(battle)
	_wipe.uncover()
	await _wipe.finished
	battle.process_mode = Node.PROCESS_MODE_INHERIT


func _on_battle_finished(player_won: bool, battle: ChessBattle, choice: DialogueChoice) -> void:
	battle.process_mode = Node.PROCESS_MODE_DISABLED
	_fade.fade_out()
	await _fade.finished
	battle.queue_free()
	_fade.fade_in()
	await _fade.finished
	_map.process_mode = Node.PROCESS_MODE_INHERIT
	_map.finish_battle(choice, player_won)


func _on_sleep_requested() -> void:
	_map.process_mode = Node.PROCESS_MODE_DISABLED
	_fade.fade_out()
	await _fade.finished
	_progress.start_next_day()
	_fade.fade_in()
	await _fade.finished
	_map.process_mode = Node.PROCESS_MODE_INHERIT
	_map.wake_up()


func _on_menu_requested() -> void:
	_map.process_mode = Node.PROCESS_MODE_DISABLED
	_start_menu.open()


func _on_start_menu_closed() -> void:
	_map.process_mode = Node.PROCESS_MODE_INHERIT
