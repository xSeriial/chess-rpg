class_name SchoolClass
extends Resource
## A subject in school with all questions a teacher may ask.

@export var subject := ""
## At least as many as Quiz.LENGTH.
@export var questions: Array[QuizQuestion] = []
