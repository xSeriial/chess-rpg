class_name ChessMove
extends RefCounted
## A move from one square to another. Castling is the move of the king.

const FILES := "abcdefgh"
const PROMOTIONS := {
	"q": ChessPiece.Kind.QUEEN,
	"r": ChessPiece.Kind.ROOK,
	"b": ChessPiece.Kind.BISHOP,
	"n": ChessPiece.Kind.KNIGHT,
}

var from: int
var to: int
## What a pawn turns into, or NONE.
var promotion: ChessPiece.Kind


func _init(
	from_square: int, to_square: int, promote_to: ChessPiece.Kind = ChessPiece.Kind.NONE
) -> void:
	from = from_square
	to = to_square
	promotion = promote_to


## Reads the notation of chess engines, e.g. e2e4 or e7e8q. The text must be valid.
static func from_uci(text: String) -> ChessMove:
	var promote_to: ChessPiece.Kind = PROMOTIONS.get(text.substr(4), ChessPiece.Kind.NONE)
	return ChessMove.new(square(text.substr(0, 2)), square(text.substr(2, 2)), promote_to)


func to_uci() -> String:
	var suffix := "" if promotion == ChessPiece.Kind.NONE else str(PROMOTIONS.find_key(promotion))
	return square_name(from) + square_name(to) + suffix


func equals(other: ChessMove) -> bool:
	return from == other.from and to == other.to and promotion == other.promotion


## The number of a square, e.g. 0 for a8.
static func square(name: String) -> int:
	return (8 - name[1].to_int()) * 8 + FILES.find(name[0])


static func square_name(number: int) -> String:
	return FILES[number % 8] + str(8 - number / 8)
