class_name OverworldMap
extends Node2D
## A map made of tile layers with a player, a dialogue box, buildings, NPCs, signs and doors.
## Everyone starts where the scene puts them.

## The player stepped on a door.
signal door_entered(door: Door)
## The player pressed Start.
signal menu_requested
## The player pressed Select.
signal select_requested
## The player agreed to a game of chess and the dialogue is over.
signal battle_requested(choice: DialogueChoice)
## The player asked for a lesson or puzzle and the dialogue is over.
signal lesson_requested(choice: DialogueChoice)
## The player wants to buy something and the dialogue is over.
signal shop_requested(stock: ShopStock)
## The player went to bed and the dialogue is over.
signal sleep_requested
## The player agreed to save and the dialogue is over.
signal save_requested

const SOLID := "solid"
const COMPANION: PackedScene = preload("res://src/overworld/companion.tscn")

## Opens by itself when a new game starts on this map.
@export var intro: Dialogue
## Opens when the player wakes up on this map. {day} stands for the number of the day.
@export var morning: Dialogue

## These two must be set before the map enters the tree if they should outlive the map.
var progress := StoryProgress.new()
var inventory := Inventory.new()

## What the player chose to do when the dialogue is over. Empty if there is nothing.
var _after_dialogue := Callable()
## Set while a teacher asks questions.
var _quiz: Quiz
var _random := RandomNumberGenerator.new()
## Null until the player has rescued the dog.
var _companion: Companion

@onready var _player: Player = $Player
@onready var _dialogue_box: DialogueBox = $DialogueBox


func _ready() -> void:
	# Whoever stands further down is drawn in front.
	y_sort_enabled = true
	_player.interacted.connect(_on_player_interacted)
	_player.stepped.connect(_on_player_stepped)
	_player.bumped.connect(_on_player_bumped)
	_player.menu_requested.connect(menu_requested.emit)
	_player.select_requested.connect(select_requested.emit)
	progress.changed.connect(_show_everyone_present)
	_show_everyone_present()
	inventory.look_changed.connect(_dress_player)
	_dress_player()
	_dialogue_box.chosen.connect(_on_choice_chosen)
	_dialogue_box.finished.connect(_on_dialogue_finished)
	for child in get_children():
		if child is StonePuzzle:
			(child as StonePuzzle).restore(progress)
	_enter(Vector2i(_player.position) / GridWalker.TILE_SIZE, Vector2i.DOWN)
	progress.changed.connect(_show_companion)
	_show_companion()


## Puts the player in front of a door, as if they just came out of it.
func leave_door(door_name: StringName) -> void:
	var door: Door = get_node(NodePath(door_name))
	var direction := door.exit_direction()
	_enter(door.cell() + direction, direction)


## Puts the player back to a saved place. Maps change, so a place that is blocked now is ignored.
func return_player(cell: Vector2i, facing: Vector2i) -> void:
	if not is_blocked(cell) and _find_door(cell) == null:
		_enter(cell, facing)


func player_cell() -> Vector2i:
	return _player.cell()


func player_facing() -> Vector2i:
	return _player.facing()


func _enter(cell: Vector2i, facing: Vector2i) -> void:
	_player.enter(cell, is_blocked, facing)
	if _companion:
		_companion.hide_behind_player()


## The dog joins the player at the place where it was found.
func _show_companion() -> void:
	if _companion or not progress.is_complete(Companion.RESCUED_STEP):
		return
	_companion = COMPANION.instantiate()
	add_child(_companion)
	_companion.follow(_player)
	for child in get_children():
		var dog := child as LostDog
		if dog and dog.cell() == _player.cell() + _player.facing():
			_companion.stand_at(dog.cell())
			_companion.turn(-_player.facing())


func start_intro() -> void:
	if intro:
		talk(intro)


## Call this when the player is back from the battle that the choice led to.
func finish_battle(choice: DialogueChoice, player_won: bool, money_factor := 1) -> void:
	if choice.played_step:
		progress.complete(choice.played_step)
	_react(choice, player_won, choice.won if player_won else choice.not_won, money_factor)


## Call this when the player is back from the lesson or puzzle that the choice led to.
func finish_lesson(choice: DialogueChoice, is_complete: bool) -> void:
	_react(choice, is_complete, null)


func _dress_player() -> void:
	_player.dress(inventory.used(Cosmetic.Kind.CLOTHES))


func _react(
	choice: DialogueChoice, is_success: bool, reaction: Dialogue, money_factor := 1
) -> void:
	if is_success and choice.win_step:
		progress.complete(choice.win_step)
	var text := reaction if reaction else Dialogue.new()
	if is_success and choice.reward:
		text = text.extended(choice.reward.give(inventory, _random, money_factor))
	if text.pages:
		talk(text)


func wake_up() -> void:
	talk(morning.filled({"day": progress.day}))


## Blocked are cells without any tile, with a solid tile on any layer, or with a building, NPC or
## sign. Open doors are free, also on a solid tile or a building.
func is_blocked(cell: Vector2i) -> bool:
	if _find_interactable(cell):
		return true
	var door := _find_door(cell)
	if door:
		return door.is_locked(progress)
	var has_tile := false
	for child in get_children():
		var building := child as Building
		if building and building.cells().has_point(cell):
			return true
		var layer := child as TileMapLayer
		var tile := layer.get_cell_tile_data(cell) if layer else null
		if tile == null:
			continue
		if tile.get_custom_data(SOLID):
			return true
		has_tile = true
	return not has_tile


func _find_interactable(cell: Vector2i) -> Interactable:
	for child in get_children():
		var interactable := child as Interactable
		if interactable and interactable.visible and interactable.cell() == cell:
			return interactable
	return null


## Shows what the player has done, and hides everyone who appears later in the story.
func _show_everyone_present() -> void:
	for child in get_children():
		var interactable := child as Interactable
		if interactable:
			interactable.show_progress(progress)


func _find_door(cell: Vector2i) -> Door:
	for child in get_children():
		var door := child as Door
		if door and door.cell() == cell:
			return door
	return null


func _on_player_stepped(cell: Vector2i) -> void:
	var door := _find_door(cell)
	if door:
		door_entered.emit(door)
		return
	for child in get_children():
		var trainer := child as Trainer
		if trainer and trainer.sees(cell, progress, is_blocked):
			_player.is_busy = true
			if _companion:
				# The trainer may need its cell.
				_companion.hide_behind_player()
			trainer.approach(cell)
			await trainer.arrived
			_player.turn(-Player.SHEET_ROWS[trainer.start_facing])
			_talk_to(trainer, _player.facing())
			return


func _on_player_bumped(cell: Vector2i, direction: Vector2i) -> void:
	var boulder := _find_interactable(cell) as Boulder
	if boulder == null or not _can_push_to(cell + direction):
		return
	_player.is_busy = true
	boulder.slide(direction)
	await boulder.stopped
	_player.is_busy = false
	for child in get_children():
		var puzzle := child as StonePuzzle
		if puzzle and puzzle.is_solved():
			progress.complete(puzzle.solved_step)
			talk(puzzle.solved)


## A boulder must not close the way out. When its puzzle is solved, it stays where it is.
func _can_push_to(cell: Vector2i) -> bool:
	for child in get_children():
		var puzzle := child as StonePuzzle
		if puzzle and progress.is_complete(puzzle.solved_step):
			return false
		var door := child as Door
		if door and cell in [door.cell(), door.cell() + door.exit_direction()]:
			return false
	return not is_blocked(cell)


func _on_player_interacted(cell: Vector2i, facing: Vector2i) -> void:
	var interactable := _find_interactable(cell)
	if interactable:
		_talk_to(interactable, facing)
		return
	if _companion and _companion.visible and _companion.cell() == cell:
		_companion.turn(-facing)
		talk(_companion.dialogue)
		return
	var door := _find_door(cell)
	if door and door.is_locked(progress) and door.locked_dialogue:
		talk(door.locked_dialogue)


func _talk_to(interactable: Interactable, player_facing: Vector2i) -> void:
	var trainer := interactable as Trainer
	if trainer and not trainer.is_beaten(progress):
		_after_dialogue = battle_requested.emit.bind(trainer.challenge())
	talk(interactable.interact(player_facing, progress, inventory))


## Shows a text. The player stands still until it is over.
func talk(dialogue: Dialogue) -> void:
	_player.is_busy = true
	_dialogue_box.open(dialogue)


func _on_choice_chosen(choice: DialogueChoice) -> void:
	if _quiz:
		_dialogue_box.open(_quiz.answer(choice))
		if _quiz.is_passed():
			_quiz = null
			progress.complete(StoryProgress.CLASS_STEP)
	elif choice.classes:
		_quiz = Quiz.new(choice.classes[_random.randi() % choice.classes.size()], _random)
		_dialogue_box.open(_quiz.start())
	elif choice.opponent:
		_after_dialogue = battle_requested.emit.bind(choice)
	elif choice.lesson:
		_after_dialogue = lesson_requested.emit.bind(choice)
	elif choice.shop:
		_after_dialogue = shop_requested.emit.bind(choice.shop)
	elif choice.is_sleep:
		_after_dialogue = sleep_requested.emit
	elif choice.is_save:
		_after_dialogue = save_requested.emit
	elif choice.win_step:
		progress.complete(choice.win_step)


func _on_dialogue_finished() -> void:
	_player.is_busy = false
	var action := _after_dialogue
	_after_dialogue = Callable()
	if action.is_valid():
		action.call()
	else:
		_see_off()


## Everyone whose time on this map is over walks to their door.
func _see_off() -> void:
	for child in get_children():
		var npc := child as Npc
		if npc and npc.wants_to_leave(progress):
			_player.is_busy = true
			if _companion:
				# It may be in the way.
				_companion.hide_behind_player()
			var door: Door = get_node(NodePath(npc.leave_door))
			npc.walk(GridPath.find(npc.cell(), door.cell(), _is_blocked_or_player))
			await npc.arrived
			npc.leave()
			_player.is_busy = false


func _is_blocked_or_player(cell: Vector2i) -> bool:
	return cell == _player.cell() or is_blocked(cell)
