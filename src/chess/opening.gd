class_name ChessOpening
extends Resource
## The first moves of a game, as they are taught. The files are in openings/.

@export var title := ""
## The side that uses the opening. It makes the last move.
@export var side := ChessPiece.Side.WHITE
## The moves of both sides from the start position, e.g. "e2e4 e7e5".
@export var moves := ""


## The move that follows on the board, or null if the board is not part of the opening. The
## moves before may have been played in another order.
func next_move(board: ChessBoard) -> ChessMove:
	var position := ChessBoard.from_fen()
	for text in moves.split(" "):
		var move := ChessMove.from_uci(text)
		if position.is_same_position(board):
			return move
		position = position.after(move)
	return null


## True if the game reached the last position of the opening.
func was_played(game: ChessGame) -> bool:
	var position := ChessBoard.from_fen()
	for text in moves.split(" "):
		position = position.after(ChessMove.from_uci(text))
	return game.was_on_board(position)
