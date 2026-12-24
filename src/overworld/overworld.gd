class_name Overworld
extends Node
## Shows one map at a time and changes it when the player walks through a door.
## The map stands still while a menu is open or a chess battle or lesson covers it.

## The player wants to change the touch buttons.
signal touch_editor_requested

const BATTLE: PackedScene = preload("res://src/chess/battle.tscn")
const LESSON: PackedScene = preload("res://src/chess/lesson.tscn")
const PUZZLE: PackedScene = preload("res://src/chess/puzzle.tscn")

const MAPS_DIR := "res://src/overworld/maps/"

@export_file("*.tscn") var first_map: String
@export var saved: Dialogue
@export var not_saved: Dialogue
## Asks before another saved game is replaced.
@export var replace_save: Dialogue

## These two can be set before the overworld enters the tree. Without a save a new game starts.
var save_file := SaveFile.new()
var save: SaveGame
## Can be replaced before the player opens the menu.
var buttons := ButtonSettings.new()

var _map: OverworldMap
var _progress := StoryProgress.new()
var _inventory := Inventory.new()
## True if the save file belongs to this game.
var _is_own_save := false

@onready var _fade: Fade = $Fade
@onready var _wipe: BattleWipe = $BattleWipe
@onready var _start_menu: StartMenu = $StartMenu
@onready var _bag: Bag = $Bag
@onready var _shop: Shop = $Shop
@onready var _world_map: WorldMap = $WorldMap
@onready var _button_screen: ButtonScreen = $ButtonScreen


func _ready() -> void:
	_start_menu.closed.connect(_continue_map)
	_start_menu.save_chosen.connect(_on_save_chosen)
	_start_menu.bag_chosen.connect(_on_bag_chosen)
	_start_menu.buttons_chosen.connect(_on_buttons_chosen)
	_bag.closed.connect(_start_menu.open)
	_button_screen.closed.connect(_start_menu.open)
	_button_screen.touch_chosen.connect(touch_editor_requested.emit)
	_shop.closed.connect(_continue_map)
	_world_map.closed.connect(_continue_map)
	if save:
		_continue_game()
	else:
		_show_map(first_map)
		_map.start_intro()


func _continue_game() -> void:
	_is_own_save = true
	_progress = save.progress
	_inventory = save.inventory
	var path := MAPS_DIR + save.map + ".tscn"
	if save.map.is_valid_filename() and ResourceLoader.exists(path):
		_show_map(path)
		_map.return_player(save.cell, save.facing)
	else:
		_show_map(first_map)


func _show_map(path: String) -> void:
	if _map:
		# Leaves the tree at once, so the camera of the next map takes over.
		remove_child(_map)
		_map.queue_free()
	_map = (load(path) as PackedScene).instantiate()
	_map.progress = _progress
	_map.inventory = _inventory
	_map.door_entered.connect(_on_door_entered)
	_map.menu_requested.connect(_on_menu_requested)
	_map.select_requested.connect(_on_select_requested)
	_map.battle_requested.connect(_on_battle_requested)
	_map.lesson_requested.connect(_on_lesson_requested)
	_map.shop_requested.connect(_on_shop_requested)
	_map.sleep_requested.connect(_on_sleep_requested)
	_map.save_requested.connect(_save_game)
	add_child(_map)
	_progress.visit(_map_name())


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
	battle.inventory = _inventory
	battle.finished.connect(_on_battle_finished.bind(battle, choice))
	_open_screen(battle)


func _on_battle_finished(player_won: bool, battle: ChessBattle, choice: DialogueChoice) -> void:
	var money_factor := battle.money_factor
	await _close_screen(battle)
	_map.finish_battle(choice, player_won, money_factor)


func _on_lesson_requested(choice: DialogueChoice) -> void:
	await _cover_map()
	var scene := PUZZLE if choice.lesson is PuzzleChallenge else LESSON
	var lesson: ChessLesson = scene.instantiate()
	lesson.lesson = choice.lesson
	lesson.inventory = _inventory
	lesson.finished.connect(_on_lesson_finished.bind(lesson, choice))
	_open_screen(lesson)


func _on_lesson_finished(is_complete: bool, lesson: ChessLesson, choice: DialogueChoice) -> void:
	await _close_screen(lesson)
	_map.finish_lesson(choice, is_complete)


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


## The world map is the only item for Select so far.
func _on_select_requested() -> void:
	if _inventory.select_item:
		_map.process_mode = Node.PROCESS_MODE_DISABLED
		_world_map.open(_map_name(), _progress)


func _map_name() -> String:
	return _map.scene_file_path.get_file().get_basename()


func _on_shop_requested(stock: ShopStock) -> void:
	_map.process_mode = Node.PROCESS_MODE_DISABLED
	_shop.open(stock.items(_progress.day), _inventory)


func _continue_map() -> void:
	_map.process_mode = Node.PROCESS_MODE_INHERIT


func _on_bag_chosen() -> void:
	_bag.open(_inventory)


func _on_buttons_chosen() -> void:
	_button_screen.open(buttons)


func _on_save_chosen() -> void:
	_map.process_mode = Node.PROCESS_MODE_INHERIT
	if _is_own_save or not save_file.exists():
		_save_game()
	else:
		_map.talk(replace_save)


func _save_game() -> void:
	var new_save := SaveGame.new()
	new_save.map = _map_name()
	new_save.cell = _map.player_cell()
	new_save.facing = _map.player_facing()
	new_save.progress = _progress
	new_save.inventory = _inventory
	var is_saved := save_file.write(new_save)
	_is_own_save = _is_own_save or is_saved
	_map.talk(saved if is_saved else not_saved)
