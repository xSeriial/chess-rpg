class_name ChessBattle
extends CanvasLayer
## A game of chess on the battle screen, seen from the side of the player.

## The result was read and the battle can be closed.
signal finished(player_won: bool)

enum State { CHOOSING, PROMOTING, SLIDING, THINKING, ENDING, TALKING }

## The pawn in front of the king: e2 for white and e7 for black.
const START_CURSORS := {ChessPiece.Side.WHITE: 52, ChessPiece.Side.BLACK: 12}
## Time to look at the final position before the text box covers a part of it.
const ENDING_TICKS := 60
## In the order of ChessBoard.PROMOTIONS.
const PROMOTION_LABELS: Array[String] = ["QUEEN", "ROOK", "BISHOP", "KNIGHT"]

@export var won: Dialogue
@export var lost: Dialogue
@export var gave_up: Dialogue
@export var stalemate: Dialogue
@export var insufficient_material: Dialogue
@export var threefold_repetition: Dialogue
@export var fifty_move_rule: Dialogue
## The last choice gives up.
@export var give_up: Dialogue

## Must be set before the battle enters the tree.
var opponent: ChessOpponent
## Can be replaced before the battle enters the tree.
var game := ChessGame.new()

var _state := State.CHOOSING
var _player_side := ChessPiece.Side.WHITE
var _picked := ChessBoard.NO_SQUARE
var _move: ChessMove
var _last_move: Array[int] = []
var _ticks := 0
var _is_over := false
var _is_weakness_told := false
var _engine := ChessEngine.new()

@onready var _view: BoardView = $Board
@onready var _status: Label = $Status/Text
@onready var _promotions: ChoiceList = $Promotions
@onready var _box: DialogueBox = $DialogueBox


func _ready() -> void:
	_view.slid.connect(_on_slid)
	_box.chosen.connect(_on_chosen)
	_box.finished.connect(_on_dialogue_finished)
	_player_side = ChessPiece.opponent(opponent.pick_side(_engine.random))
	_view.bottom_side = _player_side
	_view.cursor = START_CURSORS[_player_side]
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
		if Input.is_action_just_pressed_by_event(&"button_a", event):
			_confirm()
		elif Input.is_action_just_pressed_by_event(&"button_b", event):
			_pick(ChessBoard.NO_SQUARE)
		elif Input.is_action_just_pressed_by_event(&"button_start", event):
			_talk(give_up)
		else:
			_move_cursor(event)


func _move_cursor(event: InputEvent) -> void:
	for action in Player.DIRECTIONS:
		if Input.is_action_just_pressed_by_event(action, event):
			var cell := _view.cell_of(_view.cursor) + Player.DIRECTIONS[action]
			_view.cursor = _view.square_at(cell.clampi(0, 7))


## Picks the piece under the cursor, or moves the picked one there.
func _confirm() -> void:
	if _view.cursor not in _view.targets:
		if _targets_of(_view.cursor):
			_pick(_view.cursor)
		return
	_move = ChessMove.new(_picked, _view.cursor)
	if game.legal_moves.any(_move.equals):
		_start_move(_move)
	else:
		# Only a promotion is not legal without a piece.
		_state = State.PROMOTING
		_promotions.open(PROMOTION_LABELS)


func _pick(square: int) -> void:
	_picked = square
	_view.targets = _targets_of(square)
	if square == ChessBoard.NO_SQUARE:
		_view.highlights = _last_move
	else:
		_view.highlights = [square]


func _targets_of(square: int) -> Array[int]:
	var targets: Array[int] = []
	for move in game.legal_moves:
		if move.from == square and move.to not in targets:
			targets.append(move.to)
	return targets


func _start_move(move: ChessMove) -> void:
	_state = State.SLIDING
	_move = move
	_last_move = [move.from, move.to]
	_pick(ChessBoard.NO_SQUARE)
	_view.slide(move)


func _on_slid() -> void:
	game.play(_move)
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
		var line := Dialogue.new()
		line.pages = [opponent.weakness_text]
		_talk(line)
	elif game.board.turn == _player_side:
		_state = State.CHOOSING
	else:
		_state = State.THINKING
		_ticks = _engine.start(game, opponent) * Engine.physics_ticks_per_second / 1000
	set_physics_process(_state in [State.ENDING, State.THINKING])


## True until the opponent has said that the player hit a weakness.
func _is_weakness_new() -> bool:
	if _is_weakness_told or opponent.weakness_text.is_empty():
		return false
	return opponent.is_weakened(game, ChessPiece.opponent(_player_side))


## At most 9 characters per line.
func _status_text() -> String:
	if game.result == ChessGame.Result.CHECKMATE:
		return "CHECKMATE"
	if game.result != ChessGame.Result.ONGOING:
		return "DRAW"
	var text := "YOUR TURN" if game.board.turn == _player_side else "THINKING"
	return text + "\nCHECK!" if game.board.is_check() else text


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
	return game.result == ChessGame.Result.CHECKMATE and game.winner() == _player_side


func _talk(dialogue: Dialogue) -> void:
	_state = State.TALKING
	_box.open(dialogue)


func _on_chosen(choice: DialogueChoice) -> void:
	if choice == give_up.choices[-1]:
		_is_over = true
		_talk(gave_up)


func _on_dialogue_finished() -> void:
	if _is_over:
		finished.emit(_has_player_won())
	else:
		_next_turn()
