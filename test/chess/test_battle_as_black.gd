extends BattleTest
## Games where the player is black and the board is turned around.


func test_black_sees_the_board_turned_around() -> void:
	_start_as_black("k7/p7/8/8/8/8/8/K7 b - - 0 1")
	assert_eq(_view.bottom_side, ChessPiece.Side.BLACK)
	assert_eq(_view.cursor, ChessMove.square("e7"))
	_press(&"pad_up")
	assert_eq(_view.cursor, ChessMove.square("e6"))
	_press(&"pad_right")
	assert_eq(_view.cursor, ChessMove.square("d6"))
	for i in 8:
		_press(&"pad_left")
		_press(&"pad_down")
	assert_eq(_view.cursor, ChessMove.square("h8"))


func test_the_opponent_begins_when_the_player_is_black() -> void:
	_start_as_black()
	assert_eq(_status(), "THINKING")
	_press(&"button_a")
	assert_eq(_view.targets, NONE)
	_let_the_opponent_answer()
	assert_eq(_status(), "YOUR TURN")
	assert_eq(_view.board.side_at(_view.highlights[1]), ChessPiece.Side.WHITE)
	_press_on("e7")
	assert_eq(_view.targets, _squares("e6 e5"))
	_press_on("e5")
	simulate(_battle, SLIDE, 0.0, true)
	assert_eq(_view.board.kind_at(ChessMove.square("e5")), ChessPiece.Kind.PAWN)
	assert_eq(_status(), "THINKING")


func test_black_wins_and_loses() -> void:
	for texts: Array in [
		["8/8/8/8/8/6k1/8/r5K1 w - - 0 1", "won"], ["R6k/8/6K1/8/8/8/8/8 b - - 0 1", "lost"]
	]:
		_start_as_black(texts[0])
		assert_eq(_status(), "CHECKMATE")
		simulate(_battle, ChessBattle.ENDING_TICKS, 0.0, true)
		_assert_text_and_end(_battle.get(texts[1]))
