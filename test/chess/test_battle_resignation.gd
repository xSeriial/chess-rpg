extends BattleTest
## Opponents who are far behind give up.

## The player has two queens and two rooks more, which makes the chance reach any limit.
const HOPELESS := "4k3/p7/8/8/8/8/PQQ5/RR2K3 w - - 0 1"


func test_the_player_wins_when_the_opponent_gives_up() -> void:
	_start_game(ChessGame.new(ChessBoard.from_fen(HOPELESS)), _quitter(100))
	_play("a2", "a3")
	assert_false(_box.visible, "never at the start of a game")
	_play("a3", "a4")
	assert_true(_box.visible)
	assert_eq(_status(), "YOU WON")
	var text := TextPager.paginate(_battle.opponent_gave_up.pages)
	assert_eq(_text(), text[0])
	for page in text:
		_press(&"button_a")
		_press(&"button_a")
	assert_signal_emitted_with_parameters(_battle, "finished", [true])


func test_nobody_gives_up_with_a_limit_of_zero() -> void:
	_start_game(ChessGame.new(ChessBoard.from_fen(HOPELESS)), _quitter(0))
	for i in 2:
		_play("a%d" % (i + 2), "a%d" % (i + 3))
	assert_false(_box.visible)
	assert_eq(_status(), "YOUR TURN")


func test_the_chance_grows_faster_with_every_piece() -> void:
	var opponent := ChessOpponent.new()
	assert_eq(_chance(opponent, "4k3/pppp4/8/8/8/8/PPPP4/4K3"), 0.0, "equal")
	assert_eq(_chance(opponent, "4k3/pp6/8/8/8/8/PPPP4/4K3"), 0.0, "two pawns")
	assert_between(_chance(opponent, "4k3/pppp4/8/8/8/8/PPPP4/2B1K3"), 0.001, 0.1, "a bishop")
	assert_between(_chance(opponent, "4k3/pppp4/8/8/8/8/PPPP4/1N2K3"), 0.001, 0.1, "a knight")
	assert_between(_chance(opponent, "4k3/pppp4/8/8/8/8/PPPP4/R3K3"), 0.9, 1.1, "a rook")
	assert_between(_chance(opponent, "4k3/pppp4/8/8/8/8/PPPP4/3QK3"), 8.0, 10.0, "a queen")
	assert_eq(_chance(opponent, "4k3/pppp4/8/8/8/8/PPPP4/RQ1QK3"), 30.0, "the limit")
	assert_eq(_chance(opponent, "rq1qk3/pppp4/8/8/8/8/PPPP4/4K3"), 0.0, "the opponent is ahead")


func test_an_exchange_that_is_not_over_does_not_count() -> void:
	var game := ChessGame.new(ChessBoard.from_fen("3qk3/8/8/8/8/8/8/3QK2R w - - 0 1"))
	for move: String in ["h1h2", "e8f8", "d1d8"]:
		assert_true(game.play(ChessMove.from_uci(move)))
	assert_eq(game.lead(ChessPiece.Side.WHITE), 500, "only the rook")
	assert_eq(game.lead(ChessPiece.Side.BLACK), 0)


func test_every_opponent_of_the_game_may_give_up() -> void:
	for file in DirAccess.get_files_at("res://src/chess/opponents/"):
		var opponent: ChessOpponent = load("res://src/chess/opponents/" + file)
		assert_between(opponent.max_resign_chance, 1, 50, file)


func _quitter(limit: int) -> ChessOpponent:
	var opponent := _opponent()
	opponent.max_resign_chance = limit
	return opponent


## For black, after two quiet moves with the kings.
func _chance(opponent: ChessOpponent, pieces: String) -> float:
	var game := ChessGame.new(ChessBoard.from_fen(pieces + " w - - 0 1"))
	assert_eq(game.lead(ChessPiece.Side.WHITE), 0, "never at the start")
	for move: String in ["e1f1", "e8f8", "f1g1"]:
		assert_true(game.play(ChessMove.from_uci(move)))
	return opponent.resign_chance(game, ChessPiece.Side.BLACK)
