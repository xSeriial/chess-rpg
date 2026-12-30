class_name ChessGame
extends RefCounted
## A game of chess from its first position to its result.

## All results except checkmate are draws.
enum Result {
	ONGOING,
	CHECKMATE,
	STALEMATE,
	INSUFFICIENT_MATERIAL,
	THREEFOLD_REPETITION,
	FIFTY_MOVE_RULE,
}

## Fifty moves of each side.
const MAX_QUIET_MOVES := 100
## A capture, and the answer to it.
const LEAD_MOVES := 2
## A rook for a bishop is less than this. In hundredths of a pawn.
const CLEAR_WIN := 200

var board: ChessBoard
var result := Result.ONGOING
## The legal moves on the board, also when a draw ended the game.
var legal_moves: Array[ChessMove] = []

## The boards before the current one, oldest first.
var _past: Array[ChessBoard] = []
## The move from each of them to the next one.
var _moves: Array[ChessMove] = []


func _init(start: ChessBoard = ChessBoard.from_fen()) -> void:
	_set_board(start)


## Returns false and changes nothing if the move is illegal or the game is over.
func play(move: ChessMove) -> bool:
	if result != Result.ONGOING or not legal_moves.any(move.equals):
		return false
	_past.append(board)
	_moves.append(move)
	_set_board(board.after(move))
	return true


## Takes back the last move of either side, also after the end of the game. Returns false
## if there is none.
func take_back() -> bool:
	if _past.is_empty():
		return false
	_moves.pop_back()
	_set_board(_past.pop_back())
	return true


## Moves of both sides.
func move_count() -> int:
	return _past.size()


## The position after a number of moves. 0 is the start.
func board_after(moves: int) -> ChessBoard:
	return board if moves == move_count() else _past[moves]


## The squares of the last one of a number of moves, or nothing at the start.
func squares_of(moves: int) -> Array[int]:
	if moves == 0:
		return []
	var move := _moves[moves - 1]
	return [move.from, move.to]


## How many hundredths of a pawn one side is ahead. Takes the worst of the last positions, so
## that an exchange that is not over yet does not count. 0 at the start of a game.
func lead(side: ChessPiece.Side) -> int:
	if _past.size() < LEAD_MOVES:
		return 0
	var least := ChessEvaluation.material(board, side)
	for position: ChessBoard in _past.slice(-LEAD_MOVES):
		least = mini(least, ChessEvaluation.material(position, side))
	return maxi(least, 0)


## The piece the last move won, or NONE. An exchange for a piece of about the same worth does
## not count, only what cannot be taken back or is worth much more. What the piece itself has
## just taken there counts against it.
func last_win() -> ChessPiece.Kind:
	if _past.is_empty():
		return ChessPiece.Kind.NONE
	var before: ChessBoard = _past[-1]
	var last_move: ChessMove = _moves[-1]
	var square := last_move.to
	var victim := before.kind_at(square)
	var gain: int = ChessEvaluation.VALUES[victim]
	if legal_moves.any(func(answer: ChessMove) -> bool: return answer.to == square):
		gain -= ChessEvaluation.VALUES[before.kind_at(last_move.from)]
	if _past.size() > 1 and _past[-2].side_at(square) == before.turn:
		gain -= ChessEvaluation.VALUES[_past[-2].kind_at(square)]
	return victim if gain >= CLEAR_WIN else ChessPiece.Kind.NONE


## Only useful after checkmate.
func winner() -> ChessPiece.Side:
	return ChessPiece.opponent(board.turn)


## True if the position was already reached in this game.
func was_on_board(position: ChessBoard) -> bool:
	return position.is_same_position(board) or _past.any(position.is_same_position)


func _set_board(new_board: ChessBoard) -> void:
	board = new_board
	legal_moves = board.legal_moves()
	result = _find_result()


func _find_result() -> Result:
	if legal_moves.is_empty():
		return Result.CHECKMATE if board.is_check() else Result.STALEMATE
	if board.is_insufficient_material():
		return Result.INSUFFICIENT_MATERIAL
	if _past.filter(board.is_same_position).size() >= 2:
		return Result.THREEFOLD_REPETITION
	if board.quiet_moves >= MAX_QUIET_MOVES:
		return Result.FIFTY_MOVE_RULE
	return Result.ONGOING
