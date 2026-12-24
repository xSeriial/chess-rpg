class_name BattleLines
extends Resource
## What an opponent says when a piece is lost or won. One line is picked at random.

@export var queen_lost: Array[String] = []
@export var rook_lost: Array[String] = []
@export var bishop_lost: Array[String] = []
@export var knight_lost: Array[String] = []
@export var queen_won: Array[String] = []
@export var rook_won: Array[String] = []
@export var bishop_won: Array[String] = []
@export var knight_won: Array[String] = []


## Empty for kings and pawns.
func about(kind: ChessPiece.Kind, is_lost: bool) -> Array[String]:
	match kind:
		ChessPiece.Kind.QUEEN:
			return queen_lost if is_lost else queen_won
		ChessPiece.Kind.ROOK:
			return rook_lost if is_lost else rook_won
		ChessPiece.Kind.BISHOP:
			return bishop_lost if is_lost else bishop_won
		ChessPiece.Kind.KNIGHT:
			return knight_lost if is_lost else knight_won
	return []
