extends LessonTest
## Lessons about checkmates, and the positions in them.

const PATTERNS_DIR := "res://src/chess/patterns/"
const COACH: NpcData = preload("res://src/overworld/npcs/coach.tres")


func test_the_player_practises_in_new_positions() -> void:
	_start_lesson(PATTERNS_DIR + "back_rank_mate")
	var plan := _lesson.lesson
	_watch()
	_play_uci("d1d8")
	assert_string_contains(_page(0), "Very good")
	var mate := plan.example().start().board.after(ChessMove.from_uci("d1d8"))
	assert_true(mate.is_same_position(_view.board), "the checkmate stays on the board")
	_close_text()

	assert_true(plan.exercises[0].start().board.is_same_position(_view.board))
	assert_string_contains(" ".join(_box._pages).replace("\n", " "), "find the Back Rank Mate")
	_close_text()
	_play_uci("e2e8")
	_close_text()
	_close_text()

	_play_uci("d2d8")
	assert_false(_box.visible)
	_let_the_teacher_move()
	assert_signal_not_emitted(_lesson, "finished")
	_play_uci("d1d8")
	assert_string_contains(_page(0), "Now you know")
	assert_has(_box._pages, TextPager.paginate([plan.tip])[0])
	_close_text()
	assert_signal_emit_count(_lesson, "finished", 1)


func test_a_wrong_move_in_an_exercise_is_not_played() -> void:
	_start_lesson(PATTERNS_DIR + "back_rank_mate")
	_watch()
	_play_uci("d1d8")
	_close_text()
	_close_text()
	var board := _view.board
	_press_on("e2")
	_press_on("e7")
	assert_true(_box.visible)
	assert_true(board.is_same_position(_view.board))
	assert_eq(_view.highlights, _squares("e2"))


func test_every_checkmate_is_right_as_the_last_move() -> void:
	var puzzle := ChessPuzzle.new()
	puzzle.fen = "7k/6pp/8/8/8/1q6/r7/5K2 b - - 0 1"
	puzzle.moves = "b3b1"
	var game := puzzle.start()
	assert_eq(puzzle.side(), ChessPiece.Side.BLACK)
	assert_true(puzzle.is_right(game, 0, ChessMove.from_uci("b3b1")))
	assert_true(puzzle.is_right(game, 0, ChessMove.from_uci("b3d1")), "another checkmate")
	assert_false(puzzle.is_right(game, 0, ChessMove.from_uci("b3b2")))
	assert_false(puzzle.is_right(game, 0, ChessMove.from_uci("b3h8")), "not legal")


func test_another_checkmate_is_played_as_chosen() -> void:
	var plan := PatternLesson.new()
	plan.title = "Test"
	plan.shown = ChessPuzzle.new()
	plan.shown.fen = "7k/6pp/8/8/8/1q6/r7/5K2 b - - 0 1"
	plan.shown.moves = "b3b1"
	plan.comments = ["Mate!"]
	_start_plan(plan)
	_watch()
	_play_uci("b3d1")
	assert_eq(_view.board.kind_at(ChessMove.square("d1")), ChessPiece.Kind.QUEEN)


func test_every_pattern_is_taught_and_ends_in_checkmate() -> void:
	var taught: Array[LessonPlan] = []
	for choice in COACH.dialogue.choices:
		if choice.lesson:
			taught.append(choice.lesson)
			assert_eq(choice.label, choice.lesson.topic().to_upper())
	var files := DirAccess.get_files_at(PATTERNS_DIR)
	assert_gt(files.size(), 3)
	for file in files:
		var plan: PatternLesson = load(PATTERNS_DIR + file)
		assert_has(taught, plan, file)
		assert_eq(plan.comments.size(), plan.example().solution().size(), file)
		assert_ne(plan.tip, "", file)
		assert_gt(plan.exercises.size(), 1, file)
		_assert_checkmate(plan.example(), file)
		for exercise in plan.exercises:
			_assert_checkmate(exercise, file)


func test_the_coach_is_in_the_club() -> void:
	var map: OverworldMap = load("res://src/overworld/maps/chess_club.tscn").instantiate()
	add_child_autofree(map)
	assert_eq((map.get_node("Coach") as Npc).data, COACH)


func _assert_checkmate(puzzle: ChessPuzzle, label: String) -> void:
	var game := puzzle.start()
	for move in puzzle.solution():
		assert_true(game.play(move), label + ": " + move.to_uci())
	assert_eq(game.result, ChessGame.Result.CHECKMATE, label)
	assert_eq(game.winner(), puzzle.side(), label)
