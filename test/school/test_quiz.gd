extends GutTest

const CLASSES_DIR := "res://src/school/classes/"

var _random: RandomNumberGenerator


func before_each() -> void:
	_random = RandomNumberGenerator.new()
	_random.seed = 1


func after_each() -> void:
	TranslationServer.set_locale("en")


func test_three_right_answers_pass() -> void:
	var quiz := Quiz.new(_class(5), _random)
	var dialogue := quiz.start()
	var asked: Array[String] = []
	for i in Quiz.LENGTH:
		assert_false(quiz.is_passed())
		assert_does_not_have(asked, dialogue.pages[-1])
		asked.append(dialogue.pages[-1])
		dialogue = quiz.answer(_find(dialogue, "right"))
	assert_true(quiz.is_passed())
	assert_true(dialogue.choices.is_empty(), "the end")
	assert_false(dialogue.pages.is_empty())


func test_a_wrong_answer_repeats_the_question() -> void:
	var quiz := Quiz.new(_class(3), _random)
	var first := quiz.start()
	var again := quiz.answer(_find(first, "wrong"))
	assert_ne(again.pages[0], first.pages[0])
	assert_eq(again.pages[-1], first.pages[-1])
	var next := quiz.answer(_find(again, "right"))
	assert_ne(next.pages[-1], first.pages[-1])
	assert_false(quiz.is_passed())


func test_the_right_answer_is_not_always_at_the_same_place() -> void:
	var places := {}
	for i in 20:
		var dialogue := Quiz.new(_class(3), _random).start()
		assert_eq(dialogue.choices.size(), 3)
		places[dialogue.choices.find(_find(dialogue, "right"))] = true
	assert_eq(places.size(), 3)


func test_the_questions_are_picked_at_random() -> void:
	var asked := {}
	for i in 30:
		asked[Quiz.new(_class(5), _random).start().pages[-1]] = true
	assert_eq(asked.size(), 5)


func test_a_quiz_does_not_change_the_class() -> void:
	var school_class := _class(3)
	var quiz := Quiz.new(school_class, _random)
	quiz.answer(_find(quiz.start(), "right"))
	assert_eq(school_class.questions.size(), 3)
	assert_eq(school_class.questions[0].wrong_answers.size(), 2)


func test_every_class_has_enough_questions_that_fit_on_the_screen() -> void:
	var files := DirAccess.get_files_at(CLASSES_DIR)
	assert_gt(files.size(), 3)
	for file in files:
		var school_class: SchoolClass = load(CLASSES_DIR + file)
		assert_ne(school_class.subject, "")
		assert_gt(school_class.questions.size(), 5, file)
		var texts: Array[String] = []
		for question in school_class.questions:
			assert_does_not_have(texts, question.text)
			texts.append(question.text)
			assert_eq(question.wrong_answers.size(), 2, question.text)
			for code: String in GameLanguage.NAMES:
				TranslationServer.set_locale(code)
				_assert_fits(question)


func test_the_subject_is_translated() -> void:
	var school_class := _class(3)
	school_class.subject = "MATHS"
	TranslationServer.set_locale("de")
	assert_string_contains(Quiz.new(school_class, _random).start().pages[0], "MATHE dran")


## In the current language.
func _assert_fits(question: QuizQuestion) -> void:
	# The whole question stays visible above the answers.
	assert_eq(TextPager.paginate([tr(question.text)]).size(), 1, tr(question.text))
	var answers := (question.wrong_answers + [question.right_answer]).map(tr)
	for answer: String in answers:
		assert_eq(answers.count(answer), 1, answer)
		assert_between(answer.length(), 1, 27, answer)


func _class(size: int) -> SchoolClass:
	var school_class := SchoolClass.new()
	for i in size:
		var question := QuizQuestion.new()
		question.text = "Question %d" % i
		question.right_answer = "right"
		question.wrong_answers = ["wrong", "bad"]
		school_class.questions.append(question)
	return school_class


func _find(dialogue: Dialogue, label: String) -> DialogueChoice:
	for choice in dialogue.choices:
		if choice.label == label:
			return choice
	return null
