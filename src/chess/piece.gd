class_name ChessPiece
extends RefCounted
## The kinds of chess pieces and the two sides.

## In the order of the piece sheets in assets/pieces/.
enum Kind { NONE, KING, QUEEN, ROOK, BISHOP, KNIGHT, PAWN }
enum Side { WHITE, BLACK }


## Godot does not load other scripts that call this if the type is only written as Side.
static func opponent(side: ChessPiece.Side) -> ChessPiece.Side:
	return Side.BLACK if side == Side.WHITE else Side.WHITE
