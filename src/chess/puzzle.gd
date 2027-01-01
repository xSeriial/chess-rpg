class_name ChessPuzzle
extends Resource
## A position and the moves of both sides that solve it.

@export var fen := ChessBoard.START_FEN
## The solution, e.g. "e2e8". A promotion ends with the letter of the piece, e.g. "a7a8q".
@export var moves := ""


func start() -> ChessGame:
	return ChessGame.new(ChessBoard.from_fen(fen))


## The side to move first.
func side() -> ChessPiece.Side:
	return ChessBoard.from_fen(fen).turn


func solution() -> Array[ChessMove]:
	var solution_moves: Array[ChessMove] = []
	for text in moves.split(" "):
		solution_moves.append(ChessMove.from_uci(text))
	return solution_moves


## True for the next move of the solution. Every checkmate is right as the last move.
func is_right(game: ChessGame, index: int, move: ChessMove) -> bool:
	var right_moves := solution()
	if move.equals(right_moves[index]):
		return true
	if index < right_moves.size() - 1 or not game.legal_moves.any(move.equals):
		return false
	return ChessGame.new(game.board.after(move)).result == ChessGame.Result.CHECKMATE
