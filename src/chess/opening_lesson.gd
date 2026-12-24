class_name OpeningLesson
extends LessonPlan
## A lesson about an opening. The files are in lessons/.

@export var opening: ChessOpening


func topic() -> String:
	return opening.title


func example() -> ChessPuzzle:
	var puzzle := ChessPuzzle.new()
	puzzle.moves = opening.moves
	return puzzle


func side() -> ChessPiece.Side:
	return opening.side
