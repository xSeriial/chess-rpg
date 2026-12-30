extends BattleTest
## Games on the battle screen, played with real button presses.

const DRAWS := [
	["stalemate", "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1"],
	["insufficient_material", "7k/8/6K1/8/8/8/8/8 w - - 0 1"],
	["fifty_move_rule", "7k/8/6K1/8/8/8/8/R7 w - - 100 90"],
]


func test_shows_the_start_position() -> void:
	_start()
	assert_eq(_view.board, _battle.game.board)
	assert_eq(_view.cursor, ChessMove.square("e2"))
	assert_eq(_status(), "YOUR TURN")
	assert_false(_promotions.visible)


func test_cursor_moves_and_stops_at_the_edge() -> void:
	_start()
	_press(&"pad_up")
	_press(&"pad_left")
	assert_eq(_view.cursor, ChessMove.square("d3"))
	for i in 8:
		_press(&"pad_right")
		_press(&"pad_down")
	assert_eq(_view.cursor, ChessMove.square("h1"))
	for i in 8:
		_press(&"pad_left")
		_press(&"pad_up")
	assert_eq(_view.cursor, ChessMove.square("a8"))


func test_a_shows_the_moves_of_a_piece_and_b_puts_it_back() -> void:
	_start()
	_press(&"button_a")
	assert_eq(_view.highlights, _squares("e2"))
	assert_eq(_view.targets, _squares("e3 e4"))
	_press(&"button_b")
	assert_eq(_view.highlights, NONE)
	assert_eq(_view.targets, NONE)


func test_a_picks_another_piece_but_nothing_without_moves() -> void:
	_start()
	for square: String in ["e4", "e1", "e7"]:
		_press_on(square)
		assert_eq(_view.targets, NONE, square)
	_press_on("e2")
	_press_on("e1")
	assert_eq(_view.highlights, _squares("e2"), "the king cannot move")
	_press_on("d2")
	assert_eq(_view.highlights, _squares("d2"))


func test_the_player_moves_and_the_opponent_answers() -> void:
	_start()
	_press_on("e2")
	_press_on("e4")
	assert_eq(_view.targets, NONE)
	assert_eq(_view.highlights, _squares("e2 e4"))
	assert_eq(_battle.game.board.turn, ChessPiece.Side.WHITE, "still sliding")
	simulate(_battle, SLIDE, 0.0, true)
	assert_eq(_view.board.kind_at(ChessMove.square("e4")), ChessPiece.Kind.PAWN)
	assert_eq(_status(), "THINKING")
	_let_the_opponent_answer()
	assert_eq(_battle.game.board.turn, ChessPiece.Side.WHITE)
	assert_eq(_status(), "YOUR TURN")
	assert_eq(_view.highlights.size(), 2, "the move of the opponent")
	assert_eq(_view.board.side_at(_view.highlights[1]), ChessPiece.Side.BLACK)


func test_buttons_do_nothing_while_the_opponent_moves() -> void:
	_start()
	_press_on("e2")
	_press_on("e4")
	for status: String in ["YOUR TURN", "THINKING", "THINKING"]:
		assert_eq(_status(), status)
		_press(&"button_a")
		_press(&"button_start")
		_press(&"pad_up")
		assert_eq(_view.targets, NONE)
		assert_false(_box.visible)
		assert_eq(_view.cursor, ChessMove.square("e4"))
		simulate(_battle, SLIDE if status == "YOUR TURN" else 1, 0.0, true)


func test_the_opponent_takes_its_time_although_the_move_is_found() -> void:
	var opponent := _opponent()
	opponent.min_thinking_msec = 2000
	opponent.max_thinking_msec = 2000
	_start_game(ChessGame.new(ChessBoard.from_fen("k7/8/8/8/8/8/7p/K7 b - - 0 1")), opponent)
	simulate(_battle, 2 * Engine.physics_ticks_per_second - 1, 0.0, true)
	assert_eq(_view.highlights, NONE)
	_let_the_opponent_answer()
	assert_eq(_status().left(9), "YOUR TURN")


func test_leaving_while_the_opponent_thinks_does_not_wait_for_the_move() -> void:
	var game := ChessGame.new()
	game.play(ChessMove.from_uci("e2e4"))
	var start := Time.get_ticks_msec()
	_start_game(game, _tier("master", ChessOpponent.Colour.BLACK))
	assert_eq(_status(), "THINKING")
	remove_child(_battle)
	assert_lt(Time.get_ticks_msec() - start, 500)


func test_putting_a_piece_back_marks_the_last_move_again() -> void:
	_start()
	_play("e2", "e4")
	var last_move := _view.highlights
	_press_on("d2")
	_press(&"button_b")
	assert_eq(_view.highlights, last_move)


func test_promotion_asks_for_the_piece() -> void:
	_start("8/P6k/8/8/8/8/8/K7 w - - 0 1")
	_press_on("a7")
	_press_on("a8")
	assert_true(_promotions.visible)
	var screen := Rect2(136, 0, 104, 160)
	assert_true(screen.encloses(_promotions.get_rect()), "next to the board")
	for i in 3:
		_press(&"pad_down")
	assert_eq(_view.cursor, ChessMove.square("a8"), "the pad moves the menu")
	_press(&"button_a")
	assert_false(_promotions.visible)
	simulate(_battle, SLIDE, 0.0, true)
	assert_eq(_view.board.kind_at(ChessMove.square("a8")), ChessPiece.Kind.KNIGHT)


func test_every_promotion_label_fits_its_piece() -> void:
	for i in ChessBoard.PROMOTIONS.size():
		var kind: String = ChessPiece.Kind.find_key(ChessBoard.PROMOTIONS[i])
		assert_eq(ChessBattle.PROMOTION_LABELS[i], kind)


func test_b_cancels_a_promotion() -> void:
	_start("8/P6k/8/8/8/8/8/K7 w - - 0 1")
	_press_on("a7")
	_press_on("a8")
	_press(&"button_b")
	assert_false(_promotions.visible)
	assert_eq(_view.targets, _squares("a8"), "the pawn is still picked")
	simulate(_battle, SLIDE, 0.0, true)
	assert_eq(_battle.game.board.turn, ChessPiece.Side.WHITE)


func test_shows_check() -> void:
	_start("4k3/8/8/8/8/8/8/K3r3 w - - 0 1")
	assert_eq(_status(), "YOUR TURN\nCHECK!")


func test_winning_ends_the_battle_after_the_text() -> void:
	_start("7k/8/6K1/8/8/8/8/R7 w - - 0 1")
	_press_on("a1")
	_press_on("a8")
	simulate(_battle, SLIDE, 0.0, true)
	assert_eq(_status(), "CHECKMATE")
	assert_false(_box.visible, "time to look at the board")
	simulate(_battle, ChessBattle.ENDING_TICKS, 0.0, true)
	_assert_text_and_end(_battle.won)


func test_losing() -> void:
	_start("8/8/8/8/8/6k1/8/r5K1 w - - 0 1")
	assert_eq(_status(), "CHECKMATE")
	simulate(_battle, ChessBattle.ENDING_TICKS, 0.0, true)
	_assert_text_and_end(_battle.lost)


func test_every_draw_has_its_text(draw: Array = use_parameters(DRAWS)) -> void:
	_start(draw[1])
	assert_eq(_status(), "DRAW")
	simulate(_battle, ChessBattle.ENDING_TICKS, 0.0, true)
	_assert_text_and_end(_battle.get(draw[0]))


func test_repetition_has_its_text() -> void:
	var game := ChessGame.new()
	for text: String in ["g1f3", "g8f6", "f3g1", "f6g8", "g1f3", "g8f6", "f3g1", "f6g8"]:
		game.play(ChessMove.from_uci(text))
	_start_game(game)
	simulate(_battle, ChessBattle.ENDING_TICKS, 0.0, true)
	_assert_text_and_end(_battle.threefold_repetition)


func test_the_menu_asks_before_giving_up() -> void:
	_start()
	_choose_give_up()
	assert_eq(_text(), _battle.give_up.pages[0])
	_press(&"button_a")
	_press(&"button_a")
	assert_false(_box.visible, "NO comes first")
	_press_on("e2")
	assert_eq(_view.targets, _squares("e3 e4"), "the game goes on")
	_choose_give_up()
	_press(&"button_a")
	_press(&"pad_down")
	_press(&"button_a")
	_assert_text_and_end(_battle.gave_up)


func _choose_give_up() -> void:
	_press(&"button_start")
	_press(&"button_a")
	for i in 2:
		_press(&"pad_down")
	_press(&"button_a")
	assert_true(_box.visible)
