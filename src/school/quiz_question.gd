class_name QuizQuestion
extends Resource
## A question with one right answer.

@export_multiline var text := ""
## Answers have at most 27 characters.
@export var right_answer := ""
@export var wrong_answers: Array[String] = []
