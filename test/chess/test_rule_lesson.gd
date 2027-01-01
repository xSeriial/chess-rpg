extends LessonTest
## Lessons about special rules.

const RULES_DIR := "res://src/chess/rules/"
const EN_PASSANT := RULES_DIR + "en_passant"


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


func test_the_player_castles_on_both_sides() -> void:
	_start_lesson(RULES_DIR + "castling")
	_watch()
	_play_uci("e1g1")
	assert_eq(_view.board.kind_at(ChessMove.square("f1")), ChessPiece.Kind.ROOK)
	_let_the_teacher_move()
	_close_text()
	_close_text()
	_play_uci("e1c1")
	assert_eq(_view.board.kind_at(ChessMove.square("d1")), ChessPiece.Kind.ROOK)
	_close_text()
	_close_text()
	_press_on("e1")
	assert_does_not_have(_view.targets, ChessMove.square("g1"), "f1 is attacked")
	_press_on("c1")
	simulate(_lesson, SLIDE, 0.0, true)
	_close_text()
	assert_signal_emitted_with_parameters(_lesson, "finished", [true])


func test_the_player_chooses_the_piece_of_a_promotion() -> void:
	var promotions := _start_promotion()
	_promote("a7", "a8", 0)
	assert_eq(_view.board.kind_at(ChessMove.square("a8")), ChessPiece.Kind.QUEEN)
	_close_text()
	_close_text()
	_promote("b7", "b8", 1)
	assert_eq(_view.board.kind_at(ChessMove.square("b8")), ChessPiece.Kind.ROOK, "also mate")
	_close_text()
	_close_text()
	_promote("f7", "f8", 0)
	assert_true(_box.visible, "a queen does not win the other one")
	assert_eq(_view.board.kind_at(ChessMove.square("f8")), ChessPiece.Kind.NONE)
	_close_text()
	assert_eq(_view.highlights, _squares("f7"))
	_press_on("f8")
	_choose(3)
	_let_the_teacher_move()
	_play_uci("f8d7")
	assert_false(promotions.visible)
	_close_text()
	assert_signal_emitted_with_parameters(_lesson, "finished", [true])


func test_b_cancels_a_promotion() -> void:
	var promotions := _start_promotion()
	_press_on("a7")
	_press_on("a8")
	assert_true(promotions.visible)
	_press(&"button_b")
	assert_false(promotions.visible)
	assert_false(_box.visible)
	assert_eq(_view.targets, _squares("a8"), "the pawn is still picked")


func test_the_coach_teaches_every_rule() -> void:
	var taught := _coach_choices().map(func(c: DialogueChoice) -> LessonPlan: return c.lesson)
	for file in ResourceLoader.list_directory(RULES_DIR):
		var plan: PatternLesson = load(RULES_DIR + file)
		assert_has(taught, plan, file)
		assert_eq(plan.comments.size(), plan.example().solution().size(), file)


## Skips to the first turn of the player.
func _start_promotion() -> ChoiceList:
	_start_lesson(RULES_DIR + "promotion")
	_watch()
	return _lesson.get_node("Promotions")


func _promote(from: String, to: String, index: int) -> void:
	_press_on(from)
	_press_on(to)
	_choose(index)


func _choose(index: int) -> void:
	assert_true((_lesson.get_node("Promotions") as ChoiceList).visible)
	for i in index:
		_press(&"pad_down")
	_press(&"button_a")
	simulate(_lesson, SLIDE, 0.0, true)
