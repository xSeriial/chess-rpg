class_name PuzzleChallenge
extends LessonPlan
## A puzzle the player solves without an example or help. The files are in puzzles/.

## What to reach, as a full sentence.
@export var task := ""
@export var puzzle: ChessPuzzle


func topic() -> String:
	return task


func example() -> ChessPuzzle:
	return puzzle


func side() -> ChessPiece.Side:
	return puzzle.side()
