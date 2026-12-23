extends BattleTest
## The line of the opponent when the player completes an opening it is weak against.

const LINE := "Not again!"


func test_the_opponent_speaks_once_and_the_game_goes_on() -> void:
	_start_game(ChessGame.new(), _weak_opponent("e2e4", ChessPiece.Side.WHITE))
	_press_on("e2")
	_press_on("e4")
	simulate(_battle, SLIDE, 0.0, true)
	assert_true(_box.visible)
	assert_eq(_text(), LINE)
	assert_eq(_view.board.kind_at(ChessMove.square("e4")), ChessPiece.Kind.PAWN)
	simulate(_battle, 120, 0.0, true)
	assert_eq(_battle.game.board.turn, ChessPiece.Side.BLACK, "waits for the player")
	_close_the_text()
	_let_the_opponent_answer()
	assert_eq(_status(), "YOUR TURN")
	assert_signal_not_emitted(_battle, "finished")
	_play("a2", "a3")
	assert_false(_box.visible, "only once")
	assert_eq(_status().left(9), "YOUR TURN")


func test_the_opponent_speaks_when_the_player_is_black() -> void:
	var opponent := _weak_opponent("e2e4 c7c5", ChessPiece.Side.BLACK)
	opponent.colour = ChessOpponent.Colour.WHITE
	_start_game(ChessGame.new(), opponent)
	_let_the_opponent_answer()
	assert_false(_box.visible)
	_press_on("c7")
	_press_on("c5")
	simulate(_battle, SLIDE, 0.0, true)
	assert_eq(_text(), LINE)
	_close_the_text()
	_let_the_opponent_answer()
	assert_eq(_status(), "YOUR TURN")


func test_silent_after_another_opening_or_without_a_line() -> void:
	var opponent := _weak_opponent("e2e4", ChessPiece.Side.WHITE)
	_start_game(ChessGame.new(), opponent)
	_play("d2", "d4")
	assert_false(_box.visible)
	opponent.weakness_text = ""
	_start_game(ChessGame.new(), opponent)
	_play("e2", "e4")
	assert_false(_box.visible)
	assert_eq(_status(), "YOUR TURN")


func _weak_opponent(moves: String, side: ChessPiece.Side) -> ChessOpponent:
	var opening := ChessOpening.new()
	opening.moves = moves
	opening.side = side
	var opponent := _opponent()
	opponent.weaknesses = [opening]
	opponent.weakness_text = LINE
	return opponent


## Shows the whole page and closes it.
func _close_the_text() -> void:
	_press(&"button_a")
	_press(&"button_a")
	assert_false(_box.visible)
