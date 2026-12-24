class_name BoardInput
extends RefCounted
## Lets the player pick a piece on a board view and choose where it goes.

## The target is legal, but a promotion still needs a piece.
signal move_chosen(move: ChessMove)

## The pawn in front of the king: e2 for white and e7 for black.
const START_CURSORS := {ChessPiece.Side.WHITE: 52, ChessPiece.Side.BLACK: 12}

var game: ChessGame
## Highlighted while no piece is picked.
var last_move: Array[int] = []

var _view: BoardView
var _picked := ChessBoard.NO_SQUARE


func _init(view: BoardView, start_game: ChessGame, side: ChessPiece.Side) -> void:
	_view = view
	game = start_game
	_view.bottom_side = side
	_view.cursor = START_CURSORS[side]


func handle(event: InputEvent) -> void:
	if Input.is_action_just_pressed_by_event(&"button_a", event):
		_confirm()
	elif Input.is_action_just_pressed_by_event(&"button_b", event):
		pick(ChessBoard.NO_SQUARE)
	else:
		_move_cursor(event)


## Shows where the piece can go. NO_SQUARE puts it down.
func pick(square: int) -> void:
	_picked = square
	_view.targets = _targets_of(square)
	if square == ChessBoard.NO_SQUARE:
		_view.highlights = last_move
	else:
		_view.highlights = [square]


func _move_cursor(event: InputEvent) -> void:
	for action in Player.DIRECTIONS:
		if Input.is_action_just_pressed_by_event(action, event):
			var cell := _view.cell_of(_view.cursor) + Player.DIRECTIONS[action]
			_view.cursor = _view.square_at(cell.clampi(0, 7))


## Picks the piece under the cursor, or moves the picked one there.
func _confirm() -> void:
	if _view.cursor in _view.targets:
		move_chosen.emit(ChessMove.new(_picked, _view.cursor))
	elif _targets_of(_view.cursor):
		pick(_view.cursor)


func _targets_of(square: int) -> Array[int]:
	var targets: Array[int] = []
	for move in game.legal_moves:
		if move.from == square and move.to not in targets:
			targets.append(move.to)
	return targets
