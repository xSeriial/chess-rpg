@abstract class_name LessonTest
extends BattleTest
## Helpers for lessons, played with real button presses.

const COACH: NpcData = preload("res://src/overworld/npcs/coach.tres")

var _lesson: ChessLesson


func _start_lesson(path: String) -> void:
	_start_plan(load(path + ".tres"))


func _start_plan(plan: LessonPlan) -> void:
	var scene := "puzzle" if plan is PuzzleChallenge else "lesson"
	_lesson = load("res://src/chess/%s.tscn" % scene).instantiate()
	_lesson.lesson = plan
	add_child_autofree(_lesson)
	watch_signals(_lesson)
	_view = _lesson.get_node("Board")
	_box = _lesson.get_node("DialogueBox")


## Skips to the point where the player repeats the moves.
func _watch() -> void:
	_close_text()
	for i in _lesson.lesson.comments.size():
		_let_the_teacher_move()
		_close_text()
	_close_text()


func _let_the_teacher_move() -> void:
	assert_false(_box.visible)
	simulate(_lesson, ChessLesson.WAITING_TICKS, 0.0, true)
	simulate(_lesson, SLIDE, 0.0, true)


func _close_text() -> void:
	assert_true(_box.visible)
	var dialogue := _box._dialogue
	for i in 20:
		# The next text may open at once.
		if _box.visible and _box._dialogue == dialogue:
			_press(&"button_a")


func _read_until_the_choice() -> void:
	var choices: Control = _box.get_node("Choices")
	for i in 10:
		if not choices.visible:
			_press(&"button_a")
	assert_true(choices.visible)


## Plays a move for the side of the player.
func _play_uci(uci: String) -> void:
	_press_on(uci.left(2))
	_press_on(uci.right(2))
	simulate(_lesson, SLIDE, 0.0, true)


## The text of a page of the open dialogue.
func _page(page: int) -> String:
	assert_true(_box.visible)
	return _box._pages[page]


func _uci(index: int) -> String:
	return _lesson.lesson.example().moves.split(" ")[index]


## Of all menus of the coach.
func _coach_choices() -> Array[DialogueChoice]:
	var choices := COACH.dialogue.choices.duplicate()
	for choice in COACH.dialogue.choices:
		if choice.next:
			choices.append_array(choice.next.choices)
	return choices


func _lesson_status() -> String:
	return (_lesson.get_node("Status/Text") as Label).text
