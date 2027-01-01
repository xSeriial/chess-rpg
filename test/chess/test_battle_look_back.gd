extends BattleTest
## Looking at the moves before, with real button presses.


func test_l_and_r_go_through_the_game() -> void:
	_start_with_moves("e2e4 e7e5 g1f3 b8c6")
	var now := _battle.game.board
	_press(&"button_l")
	_assert_shown(3, "g1 f3")
	_press(&"button_l")
	_assert_shown(2, "e7 e5")
	_press(&"button_r")
	_assert_shown(3, "g1 f3")
	for i in 6:
		_press(&"button_l")
	assert_eq(_status(), "MOVE\n0/4", "stops at the start")
	assert_eq(_view.highlights, NONE)
	assert_true(_view.board.is_same_position(ChessBoard.from_fen()))
	for i in 6:
		_press(&"button_r")
	assert_eq(_view.board, now)
	assert_eq(_status(), "YOUR TURN")
	assert_eq(_battle.game.board, now)
	assert_eq(_battle.game.move_count(), 4)


func test_a_b_and_start_lead_back_to_the_game() -> void:
	_start()
	_play("e2", "e4")
	var last_move := _view.highlights
	for action: StringName in [&"button_a", &"button_b", &"button_start"]:
		for i in 2:
			_press(&"button_l")
		assert_eq(_status(), "MOVE\n0/2")
		_press(action)
		assert_eq(_status(), "YOUR TURN", action)
		assert_eq(_view.board, _battle.game.board)
		assert_eq(_view.highlights, last_move, "marked again")
		assert_false(_box.visible)
	_play("d2", "d4")
	assert_eq(_battle.game.move_count(), 4, "the game goes on")


func test_a_picked_piece_is_put_back() -> void:
	_start_with_moves("e2e4 e7e5")
	_press_on("d2")
	_press(&"button_l")
	assert_eq(_view.targets, NONE)
	_press(&"button_a")
	assert_eq(_view.targets, NONE, "A only leads back")
	_press_on("d4")
	assert_eq(_battle.game.move_count(), 2)


func test_nothing_to_see_before_the_first_move() -> void:
	_start()
	_press(&"button_l")
	assert_eq(_status(), "YOUR TURN")
	_press(&"button_r")
	assert_eq(_status(), "YOUR TURN")


func test_not_while_the_opponent_thinks_but_the_own_move_is_marked() -> void:
	_start()
	_press_on("e2")
	_press_on("e4")
	simulate(_battle, SLIDE, 0.0, true)
	_press(&"button_l")
	assert_eq(_status(), "THINKING")
	assert_eq(_view.highlights, _squares("e2 e4"))


func test_the_menu_explains_the_buttons() -> void:
	_start()
	_press(&"button_start")
	_press(&"button_a")
	_press(&"pad_down")
	_press(&"button_a")
	assert_string_contains(_text(), "Press L")
	for i in 6:
		if _box.visible:
			_press(&"button_a")
	assert_eq(_status(), "YOUR TURN")


func _start_with_moves(moves: String) -> void:
	var game := ChessGame.new()
	for move in moves.split(" "):
		assert_true(game.play(ChessMove.from_uci(move)))
	_start_game(game)


func _assert_shown(moves: int, squares: String) -> void:
	assert_eq(_status(), "MOVE\n%d/4" % moves)
	assert_eq(_view.highlights, _squares(squares))
	assert_eq(_view.board, _battle.game.board_after(moves))
