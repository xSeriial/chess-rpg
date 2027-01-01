class_name ChessBattle
extends CanvasLayer
## A game of chess on the battle screen, seen from the side of the player.

## The result was read and the battle can be closed.
signal finished(player_won: bool)

enum State { CHOOSING, LOOKING_BACK, PROMOTING, SLIDING, THINKING, ANALYSING, ENDING, TALKING }

## Time to look at the final position before the text box covers a part of it.
const ENDING_TICKS := 60
## In the order of ChessBoard.PROMOTIONS.
const PROMOTION_LABELS: Array[String] = ["QUEEN", "ROOK", "BISHOP", "KNIGHT"]

const THINKING_TEXT := "THINKING"
## Finds the moves that items show.
const ANALYST: ChessOpponent = preload("res://src/chess/opponents/analyst.tres")

@export var won: Dialogue
@export var lost: Dialogue
@export var opponent_gave_up: Dialogue
@export var gave_up: Dialogue
@export var stalemate: Dialogue
@export var insufficient_material: Dialogue
@export var threefold_repetition: Dialogue
@export var fifty_move_rule: Dialogue
## Opens with Start. The first choice opens the items, and others explain how to look back and
## lead to give_up.
@export var menu: Dialogue
## The last choice gives up.
@export var give_up: Dialogue

## Must be set before the battle enters the tree.
var opponent: ChessOpponent
## Can be replaced before the battle enters the tree.
var game := ChessGame.new()
## Can be set before the battle enters the tree. Its cosmetics are shown, and its items used.
var inventory := Inventory.new()
## A win gives this many times the coins.
var money_factor := 1

var _state := State.CHOOSING
var _player_side := ChessPiece.Side.WHITE
var _input: BoardInput
var _move: ChessMove
var _ticks := 0
## After how many moves the shown position was, while the player looks back.
var _shown_moves := 0
var _is_over := false
var _has_opponent_given_up := false
var _is_weakness_told := false
var _is_opponent_distracted := false
## What the opponent wants to say about the last move.
var _comment := ""
## The item whose move is shown on the board until the player moves.
var _shown: BattleItem
var _engine := ChessEngine.new()

@onready var _view: BoardView = $Board
@onready var _status: Label = $Status/Text
@onready var _promotions: ChoiceList = $Promotions
@onready var _box: DialogueBox = $DialogueBox
@onready var _bag: BattleBag = $BattleBag


func _ready() -> void:
	_view.slid.connect(_on_slid)
	_view.dress(inventory)
	_bag.picked.connect(_use)
	_bag.closed.connect(_next_turn)
	_box.chosen.connect(_on_chosen)
	_box.finished.connect(_on_dialogue_finished)
	_player_side = ChessPiece.opponent(opponent.pick_side(_engine.random))
	_input = BoardInput.new(_view, game, _player_side)
	_input.move_chosen.connect(_on_move_chosen)
	_next_turn()


func _exit_tree() -> void:
	_engine.cancel()
	_engine.finish()


func _physics_process(_delta: float) -> void:
	_ticks -= 1
	if _ticks > 0 or _engine.is_thinking():
		return
	set_physics_process(false)
	if _state == State.THINKING:
		_start_move(_engine.finish())
	elif _state == State.ANALYSING:
		_show_move(_engine.finish())
	else:
		_is_over = true
		_talk(_result_text())


func _unhandled_input(event: InputEvent) -> void:
	if _state == State.PROMOTING:
		if Input.is_action_just_pressed_by_event(&"button_a", event):
			_promotions.hide()
			_move.promotion = ChessBoard.PROMOTIONS[_promotions.selected]
			_start_move(_move)
		elif Input.is_action_just_pressed_by_event(&"button_b", event):
			_promotions.hide()
			_state = State.CHOOSING
	elif _state == State.CHOOSING:
		if Input.is_action_just_pressed_by_event(&"button_start", event):
			_talk(menu)
		elif Input.is_action_just_pressed_by_event(&"button_l", event):
			_look_at(game.move_count() - 1)
		else:
			_input.handle(event)
	elif _state == State.LOOKING_BACK:
		_look_around(event)


func _look_around(event: InputEvent) -> void:
	if Input.is_action_just_pressed_by_event(&"button_l", event):
		_look_at(_shown_moves - 1)
	elif Input.is_action_just_pressed_by_event(&"button_r", event):
		_look_at(_shown_moves + 1)
	else:
		for action: StringName in [&"button_a", &"button_b", &"button_start"]:
			if Input.is_action_just_pressed_by_event(action, event):
				_look_at(game.move_count())


## Shows the position after a number of moves. The last one leads back to the game.
func _look_at(moves: int) -> void:
	if moves < 0:
		return
	_shown_moves = moves
	_input.pick(ChessBoard.NO_SQUARE)
	_view.board = game.board_after(moves)
	if moves == game.move_count():
		_state = State.CHOOSING
		_status.text = _status_text()
	else:
		_state = State.LOOKING_BACK
		_view.highlights = game.squares_of(moves)
		_status.text = tr("MOVE") + "\n%d/%d" % [moves, game.move_count()]


func _on_move_chosen(move: ChessMove) -> void:
	if game.legal_moves.any(move.equals):
		_start_move(move)
	else:
		# Only a promotion is not legal without a piece.
		_move = move
		_state = State.PROMOTING
		_promotions.open(PROMOTION_LABELS)


func _start_move(move: ChessMove) -> void:
	_state = State.SLIDING
	_move = move
	_shown = null
	_view.has_xray = false
	_input.last_move = [move.from, move.to]
	_input.pick(ChessBoard.NO_SQUARE)
	_view.slide(move)


func _on_slid() -> void:
	game.play(_move)
	_comment = opponent.comment(game, ChessPiece.opponent(_player_side), _engine.random)
	_next_turn()


## Also continues the game after a text.
func _next_turn() -> void:
	_view.board = game.board
	_status.text = _status_text()
	if game.result != ChessGame.Result.ONGOING:
		_state = State.ENDING
		_ticks = ENDING_TICKS
	elif _is_weakness_new():
		_is_weakness_told = true
		_say(opponent.weakness_text)
	elif _comment:
		var line := _comment
		_comment = ""
		_say(line)
	elif game.board.turn == _player_side:
		_state = State.CHOOSING
	elif _does_opponent_give_up():
		_has_opponent_given_up = true
		_is_over = true
		_status.text = _status_text()
		_talk(opponent_gave_up)
	else:
		_state = State.THINKING
		_think(game, opponent.distracted() if _is_opponent_distracted else opponent)
		_is_opponent_distracted = false
	set_physics_process(_state in [State.ENDING, State.THINKING])


func _think(about: ChessGame, thinker: ChessOpponent) -> void:
	_ticks = _engine.start(about, thinker) * Engine.physics_ticks_per_second / 1000
	set_physics_process(true)


func _use(item: BattleItem) -> void:
	if not _can_help(item):
		_talk(item.useless)
		return
	inventory.add(item.id(), -1)
	match item.effect:
		BattleItem.Effect.TAKE_BACK:
			_take_back()
		BattleItem.Effect.BEST_MOVE:
			_analyse(item, game)
		BattleItem.Effect.THREAT:
			_analyse(item, ChessGame.new(game.board.after_passing()))
		BattleItem.Effect.DISTRACTION:
			_is_opponent_distracted = true
		BattleItem.Effect.DOUBLE_COINS:
			money_factor = 2
		BattleItem.Effect.XRAY:
			_view.has_xray = true
	if item.used:
		_talk(item.used)


func _can_help(item: BattleItem) -> bool:
	# A move that is already shown does not help again.
	var can_help := _shown != item
	match item.effect:
		BattleItem.Effect.TAKE_BACK:
			can_help = game.move_count() >= 2
		BattleItem.Effect.THREAT:
			# In check, passing would lose the king.
			if game.board.is_check() or game.board.after_passing().legal_moves().is_empty():
				can_help = false
		BattleItem.Effect.DISTRACTION:
			# Some opponents never look at the answer anyway.
			can_help = not _is_opponent_distracted and opponent.mistake_chance < 100
		BattleItem.Effect.DOUBLE_COINS:
			can_help = money_factor == 1
		BattleItem.Effect.XRAY:
			can_help = not _view.has_xray
	return can_help


func _take_back() -> void:
	for i in 2:
		game.take_back()
	_shown = null
	_view.board = game.board
	_input.last_move = game.squares_of(game.move_count())
	_input.pick(ChessBoard.NO_SQUARE)


func _analyse(item: BattleItem, about: ChessGame) -> void:
	_shown = item
	_state = State.ANALYSING
	_status.text = tr(THINKING_TEXT)
	_think(about, ANALYST)


func _show_move(move: ChessMove) -> void:
	_input.last_move = [move.from, move.to]
	_input.pick(ChessBoard.NO_SQUARE)
	_next_turn()


func _does_opponent_give_up() -> bool:
	var chance := opponent.resign_chance(game, ChessPiece.opponent(_player_side))
	return _engine.random.randf_range(0, 100) < chance


## True until the opponent has said that the player hit a weakness.
func _is_weakness_new() -> bool:
	if _is_weakness_told or opponent.weakness_text.is_empty():
		return false
	return opponent.is_weakened(game, ChessPiece.opponent(_player_side))


## At most 9 characters per line.
func _status_text() -> String:
	if _has_opponent_given_up:
		return tr("YOU WON")
	if game.result == ChessGame.Result.CHECKMATE:
		return tr("CHECKMATE")
	if game.result != ChessGame.Result.ONGOING:
		return tr("DRAW")
	if _shown:
		return tr("CHECK!" if game.board.is_check() else "YOUR TURN") + "\n" + tr(_shown.status)
	var text := tr("YOUR TURN" if game.board.turn == _player_side else THINKING_TEXT)
	return text + "\n" + tr("CHECK!") if game.board.is_check() else text


func _result_text() -> Dialogue:
	match game.result:
		ChessGame.Result.STALEMATE:
			return stalemate
		ChessGame.Result.INSUFFICIENT_MATERIAL:
			return insufficient_material
		ChessGame.Result.THREEFOLD_REPETITION:
			return threefold_repetition
		ChessGame.Result.FIFTY_MOVE_RULE:
			return fifty_move_rule
	return won if _has_player_won() else lost


func _has_player_won() -> bool:
	if _has_opponent_given_up:
		return true
	return game.result == ChessGame.Result.CHECKMATE and game.winner() == _player_side


func _say(line: String) -> void:
	var dialogue := Dialogue.new()
	dialogue.pages = [line]
	_talk(dialogue)


func _talk(dialogue: Dialogue) -> void:
	_state = State.TALKING
	_box.open(dialogue)


func _on_chosen(choice: DialogueChoice) -> void:
	if choice == menu.choices[0]:
		_bag.open(inventory)
	elif choice == give_up.choices[-1]:
		_is_over = true
		_talk(gave_up)


func _on_dialogue_finished() -> void:
	if _is_over:
		finished.emit(_has_player_won())
	elif not _bag.visible:
		_next_turn()
