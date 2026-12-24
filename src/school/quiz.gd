class_name Quiz
extends RefCounted
## A few questions from a class, one after the other. A wrong answer repeats the question.

const LENGTH := 3
## The step of the story that a passed quiz completes.
const PASSED_STEP := &"class_passed"

var _subject := ""
var _questions: Array[QuizQuestion] = []
var _random: RandomNumberGenerator
var _right_choice: DialogueChoice


func _init(school_class: SchoolClass, random: RandomNumberGenerator) -> void:
	_subject = school_class.subject
	_random = random
	var pool := school_class.questions.duplicate()
	while pool and _questions.size() < LENGTH:
		_questions.append(pool.pop_at(random.randi() % pool.size()))


func is_passed() -> bool:
	return _questions.is_empty()


func start() -> Dialogue:
	return _ask("Today's class is %s. Here is your first question!" % _subject)


## Takes a choice of the last dialogue and returns the next one.
func answer(choice: DialogueChoice) -> Dialogue:
	if choice != _right_choice:
		return _ask("Not quite. Think again!")
	_questions.pop_front()
	if not is_passed():
		return _ask("That is right!")
	var end := Dialogue.new()
	end.pages = ["That is right! You passed today's class. Well done!"]
	return end


func _ask(comment: String) -> Dialogue:
	var question := _questions[0]
	var dialogue := Dialogue.new()
	dialogue.pages = [comment, question.text]
	for text in question.wrong_answers:
		dialogue.choices.append(_choice(text))
	_right_choice = _choice(question.right_answer)
	dialogue.choices.insert(_random.randi_range(0, dialogue.choices.size()), _right_choice)
	return dialogue


func _choice(label: String) -> DialogueChoice:
	var choice := DialogueChoice.new()
	choice.label = label
	return choice
