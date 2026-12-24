class_name Overworld
extends Node
## Shows one map at a time and changes it when the player walks through a door.
## The map stands still while the start menu is open or a chess battle or lesson covers it.

const BATTLE: PackedScene = preload("res://src/chess/battle.tscn")
const LESSON: PackedScene = preload("res://src/chess/lesson.tscn")
const PUZZLE: PackedScene = preload("res://src/chess/puzzle.tscn")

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
	_map.lesson_requested.connect(_on_lesson_requested)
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
	await _cover_map()
	var battle: ChessBattle = BATTLE.instantiate()
	battle.opponent = choice.opponent
	battle.finished.connect(_on_battle_finished.bind(battle, choice))
	_open_screen(battle)


func _on_battle_finished(player_won: bool, battle: ChessBattle, choice: DialogueChoice) -> void:
	await _close_screen(battle)
	_map.finish_battle(choice, player_won)


func _on_lesson_requested(choice: DialogueChoice) -> void:
	await _cover_map()
	var scene := PUZZLE if choice.lesson is PuzzleChallenge else LESSON
	var lesson: ChessLesson = scene.instantiate()
	lesson.lesson = choice.lesson
	lesson.finished.connect(_on_lesson_finished.bind(lesson, choice))
	_open_screen(lesson)


func _on_lesson_finished(is_complete: bool, lesson: ChessLesson, choice: DialogueChoice) -> void:
	await _close_screen(lesson)
	if is_complete and choice.win_step:
		_progress.complete(choice.win_step)


func _cover_map() -> void:
	_map.process_mode = Node.PROCESS_MODE_DISABLED
	_wipe.cover()
	await _wipe.finished


## Shows a screen with a chess board in front of the covered map.
func _open_screen(screen: Node) -> void:
	screen.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(screen)
	_wipe.uncover()
	await _wipe.finished
	screen.process_mode = Node.PROCESS_MODE_INHERIT


func _close_screen(screen: Node) -> void:
	screen.process_mode = Node.PROCESS_MODE_DISABLED
	_fade.fade_out()
	await _fade.finished
	screen.queue_free()
	_fade.fade_in()
	await _fade.finished
	_map.process_mode = Node.PROCESS_MODE_INHERIT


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
