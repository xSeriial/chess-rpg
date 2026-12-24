@abstract class_name LessonPlan
extends Resource
## What a teacher shows and says: an example, and positions to practise afterwards.

## One text for every move of the example.
@export_multiline var comments: Array[String] = []
## Said at the end.
@export_multiline var tip := ""
@export var exercises: Array[ChessPuzzle] = []

## The name of what the player learns.
@abstract func topic() -> String

@abstract func example() -> ChessPuzzle

## The side the player has in the example.
@abstract func side() -> ChessPiece.Side
