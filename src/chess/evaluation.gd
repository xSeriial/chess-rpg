class_name ChessEvaluation
extends RefCounted
## Judges a position without looking ahead. Counts in hundredths of a pawn.

## In the order of ChessPiece.Kind.
const VALUES: Array[int] = [0, 0, 900, 500, 330, 320, 100]
## For each step closer to the centre.
const CENTRE_BONUS: Array[int] = [0, -10, 2, 1, 5, 9, 3]
const ENDGAME_KING_CENTRE_BONUS := 10
## For each row from the home row to the one before the promotion.
const PAWN_ADVANCE: Array[int] = [0, 0, 0, 0, 20, 50]
## Pieces except kings and pawns, of both sides together.
const ENDGAME_MATERIAL := 2600

## The worth of each piece on each square, positive for white. Pieces as in ChessBoard.
static var _scores := _make_scores()


## Positive if the side to move is better.
static func evaluate(board: ChessBoard) -> int:
	var score := 0
	var material := 0
	var kings := 0
	var pieces := board.pieces()
	for square in 64:
		var piece := pieces[square]
		if piece == ChessPiece.Kind.NONE:
			continue
		score += _scores[piece * 64 + square]
		var kind := piece % ChessBoard.BLACK_PIECE
		if kind == ChessPiece.Kind.KING:
			kings += _centrality(square) if piece == kind else -_centrality(square)
		elif kind != ChessPiece.Kind.PAWN:
			material += VALUES[kind]
	if material <= ENDGAME_MATERIAL:
		score += kings * (ENDGAME_KING_CENTRE_BONUS - CENTRE_BONUS[ChessPiece.Kind.KING])
	return score if board.turn == ChessPiece.Side.WHITE else -score


## The pieces of one side minus those of the other, wherever they stand.
static func material(board: ChessBoard, side: ChessPiece.Side) -> int:
	var score := 0
	for piece in board.pieces():
		var value := VALUES[piece % ChessBoard.BLACK_PIECE]
		score += value if piece < ChessBoard.BLACK_PIECE else -value
	return score if side == ChessPiece.Side.WHITE else -score


static func _make_scores() -> PackedInt32Array:
	var scores := PackedInt32Array()
	scores.resize(2 * ChessBoard.BLACK_PIECE * 64)
	for kind: int in ChessPiece.Kind.values():
		for square in 64:
			var score := VALUES[kind] + CENTRE_BONUS[kind] * _centrality(square)
			if kind == ChessPiece.Kind.PAWN:
				score += PAWN_ADVANCE[clampi(6 - square / 8, 0, 5)]
			scores[kind * 64 + square] = score
			# Black sees the board upside down.
			scores[(kind + ChessBoard.BLACK_PIECE) * 64 + (square ^ 56)] = -score
	return scores


## 0 in the corners, 6 in the centre.
static func _centrality(square: int) -> int:
	var file := square % 8
	var row := square / 8
	return mini(file, 7 - file) + mini(row, 7 - row)
