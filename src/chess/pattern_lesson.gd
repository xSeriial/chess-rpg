class_name PatternLesson
extends LessonPlan
## A lesson about a way to give checkmate. The files are in patterns/.

@export var title := ""
@export var shown: ChessPuzzle


func topic() -> String:
	return title


func example() -> ChessPuzzle:
	return shown


func side() -> ChessPiece.Side:
	return shown.side()
