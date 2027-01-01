extends LessonTest
## Lessons about special rules.

const RULES_DIR := "res://src/chess/rules/"
const EN_PASSANT := RULES_DIR + "en_passant"
const COACH: NpcData = preload("res://src/overworld/npcs/coach.tres")


func test_the_player_captures_en_passant() -> void:
	_start_lesson(EN_PASSANT)
	var plan := _lesson.lesson
	_watch()
	_play_uci("e4e5")
	_let_the_teacher_move()
	_play_uci("e5d6")
	assert_eq(_view.board.kind_at(ChessMove.square("d5")), ChessPiece.Kind.NONE, "captured")
	assert_eq(_view.board.kind_at(ChessMove.square("d6")), ChessPiece.Kind.PAWN)
	_close_text()
	_close_text()
	for i in plan.exercises.size():
		var moves := plan.exercises[i].moves.split(" ")
		_play_uci(moves[0])
		_let_the_teacher_move()
		_play_uci(moves[2])
		if i < plan.exercises.size() - 1:
			_close_text()
			_close_text()
	assert_has(_box._pages, TextPager.paginate([plan.tip])[0], "only right after the double step")
	_close_text()
	assert_signal_emitted_with_parameters(_lesson, "finished", [true])


func test_every_position_ends_with_en_passant_right_after_the_double_step() -> void:
	var plan: PatternLesson = load(EN_PASSANT + ".tres")
	for puzzle: ChessPuzzle in [plan.example()] + plan.exercises:
		var game := puzzle.start()
		var moves := puzzle.solution()
		for i in moves.size() - 1:
			assert_true(game.play(moves[i]), puzzle.moves)
		assert_eq(absi(moves[-2].to - moves[-2].from), 16, "a double step")
		assert_eq(game.board.kind_at(moves[-1].to), ChessPiece.Kind.NONE, "an empty square")
		assert_eq(game.board.kind_at(moves[-1].from), ChessPiece.Kind.PAWN)
		assert_true(game.play(moves[-1]), puzzle.moves)
		assert_eq(game.board.kind_at(moves[-2].to), ChessPiece.Kind.NONE, "the pawn is gone")


func test_the_coach_teaches_every_rule() -> void:
	var taught := COACH.dialogue.choices.map(func(c: DialogueChoice) -> LessonPlan: return c.lesson)
	for file in ResourceLoader.list_directory(RULES_DIR):
		var plan: PatternLesson = load(RULES_DIR + file)
		assert_has(taught, plan, file)
		assert_eq(plan.comments.size(), plan.example().solution().size(), file)
