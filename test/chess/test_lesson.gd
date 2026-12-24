extends BattleTest
## Lessons about openings, played with real button presses.

const LESSONS_DIR := "res://src/chess/lessons/"
const OPENINGS_DIR := "res://src/chess/openings/"
const NPCS_DIR := "res://src/overworld/npcs/"
const SHEET := "res://assets/characters/opening_teacher.png"

var _lesson: ChessLesson


func test_the_teacher_shows_every_move_with_a_comment() -> void:
	_start_lesson("french_defence")
	assert_eq(_lesson_status(), "WATCH")
	assert_eq(_view.bottom_side, ChessPiece.Side.BLACK)
	assert_string_contains(" ".join(_page(0).split("\n")), "French Defence")
	_close_text()
	var board := ChessBoard.from_fen()
	for i in 6:
		assert_eq(_lesson_status(), "WATCH")
		_let_the_teacher_move()
		board = board.after(ChessMove.from_uci(_uci(i)))
		assert_true(board.is_same_position(_view.board), _uci(i))
		assert_eq(_page(0), TextPager.paginate([_lesson.lesson.comments[i]])[0])
		_close_text()
	assert_string_contains(_page(0), "your turn")


func test_the_player_repeats_only_their_own_moves() -> void:
	_start_lesson("french_defence")
	_watch()
	assert_true(ChessBoard.from_fen().is_same_position(_view.board), "from the start")
	for i in 6:
		if i % 2 == 0:
			assert_eq(_lesson_status(), "WATCH")
			_let_the_teacher_move()
		else:
			assert_eq(_lesson_status(), "YOUR TURN")
			assert_false(_box.visible)
			_press_on(_uci(i).left(2))
			_press_on(_uci(i).right(2))
			simulate(_lesson, SLIDE, 0.0, true)
	assert_string_contains(_page(0), "Now you know")
	assert_signal_not_emitted(_lesson, "finished")
	_close_text()
	assert_signal_emit_count(_lesson, "finished", 1)


func test_a_wrong_move_is_not_played_and_shows_the_right_piece() -> void:
	_start_lesson("italian_game")
	_watch()
	_press_on("d2")
	_press_on("d4")
	assert_true(_box.visible)
	assert_true(ChessBoard.from_fen().is_same_position(_view.board))
	assert_eq(_view.highlights, _squares("e2"))
	assert_eq(_view.cursor, ChessMove.square("e2"))
	_close_text()
	_press_on("e4")
	simulate(_lesson, SLIDE, 0.0, true)
	assert_eq(_view.board.kind_at(ChessMove.square("e4")), ChessPiece.Kind.PAWN)


func test_start_stops_the_lesson_after_a_question() -> void:
	_start_lesson("italian_game")
	_press(&"button_start")
	_read_until_the_choice()
	_press(&"button_a")
	assert_signal_not_emitted(_lesson, "finished")
	assert_string_contains(_page(0), "This is the", "the text comes back")
	_close_text()
	_let_the_teacher_move()
	_press(&"button_start")
	_press(&"button_start")
	_read_until_the_choice()
	_press(&"button_a")
	assert_eq(_page(0), TextPager.paginate([_lesson.lesson.comments[0]])[0], "the comment too")
	_press(&"button_start")
	_read_until_the_choice()
	_press(&"pad_down")
	_press(&"button_a")
	assert_signal_emit_count(_lesson, "finished", 1)


func test_start_works_while_the_player_repeats() -> void:
	_start_lesson("italian_game")
	_watch()
	_press(&"button_start")
	_read_until_the_choice()
	_press(&"button_a")
	assert_signal_not_emitted(_lesson, "finished")
	_press_on("e2")
	assert_eq(_view.highlights, _squares("e2"), "still the turn of the player")


func test_every_opening_has_a_lesson_with_a_teacher() -> void:
	var taught: Array[OpeningLesson] = []
	for file in DirAccess.get_files_at(NPCS_DIR):
		var data: NpcData = load(NPCS_DIR + file)
		for choice in data.dialogue.choices:
			if choice.lesson:
				taught.append(choice.lesson)
				assert_eq(data.image.resource_path, SHEET, file + " looks like all teachers")
				assert_eq(choice.label, choice.lesson.opening.title.to_upper())
	for file in DirAccess.get_files_at(OPENINGS_DIR):
		var lesson: OpeningLesson = load(LESSONS_DIR + file)
		assert_not_null(lesson, file)
		assert_eq(lesson.opening, load(OPENINGS_DIR + file))
		assert_eq(lesson.comments.size(), lesson.opening.moves.split(" ").size(), file)
		assert_does_not_have(lesson.comments, "")
		assert_ne(lesson.tip, "")
		assert_has(taught, lesson, file + " is taught by somebody")


func _start_lesson(file: String) -> void:
	_lesson = load("res://src/chess/lesson.tscn").instantiate()
	_lesson.lesson = load(LESSONS_DIR + file + ".tres")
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


## The text of a page of the open dialogue.
func _page(page: int) -> String:
	assert_true(_box.visible)
	return _box._pages[page]


func _uci(index: int) -> String:
	return _lesson.lesson.opening.moves.split(" ")[index]


func _lesson_status() -> String:
	return (_lesson.get_node("Status/Text") as Label).text
