extends GutTest

const TIME := 1500
const TIERS := ["beginner", "novice", "club", "expert", "master"]


func test_takes_a_free_piece() -> void:
	assert_eq(_find("k7/8/8/3q4/8/2N5/8/K7 w - - 0 1", 1), "c3d5")


func test_does_not_take_a_protected_piece_with_a_better_one() -> void:
	assert_ne(_find("k7/8/2p5/3p4/8/8/8/K2Q4 w - - 0 1", 1), "d1d5")


func test_finds_mate_in_one() -> void:
	assert_eq(_find("7k/8/6K1/8/8/8/8/R7 w - - 0 1", 2), "a1a8")


func test_finds_mate_in_two() -> void:
	# The rooks take one row after the other.
	var game := _game("7k/8/8/R7/1R6/8/8/K7 w - - 0 1")
	for i in 3:
		game.play(ChessEngine.new().find_move(game, _opponent(4), TIME))
	assert_eq(game.result, ChessGame.Result.CHECKMATE)


func test_a_careless_opponent_does_not_miss_a_mate_it_sees() -> void:
	for i in 10:
		assert_eq(_find("7k/8/6K1/8/8/8/8/R7 w - - 0 1", 2, 0, 300, i), "a1a8")


func test_finds_mate_with_the_last_quiet_move() -> void:
	for i in 10:
		assert_eq(_find("7k/8/6K1/8/8/8/8/R7 w - - 99 90", 2, 0, 0, i), "a1a8")


func test_does_not_trade_into_a_dead_draw() -> void:
	# Taking the knight loses the last pawn.
	assert_ne(_find("8/8/8/8/2k5/1n6/P7/K1B5 w - - 0 1", 3), "a2b3")


func test_sees_a_promotion_as_the_answer() -> void:
	# The rook must guard d1.
	assert_has(["h5h1", "h5d5"], _find("k7/8/8/7R/8/8/K2p4/8 w - - 0 1", 1))


func test_avoids_stalemate_when_winning() -> void:
	var game := _game("7k/8/5K2/8/8/8/8/6Q1 w - - 0 1")
	game.play(ChessEngine.new().find_move(game, _opponent(2), TIME))
	assert_ne(game.result, ChessGame.Result.STALEMATE)


func test_avoids_repeating_a_position_when_winning() -> void:
	var game := _game("k7/8/8/8/8/8/8/KQ6 w - - 0 1")
	for text: String in ["b1b2", "a8a7", "b2b1", "a7a8"]:
		game.play(ChessMove.from_uci(text))
	var move := ChessEngine.new().find_move(game, _opponent(2), TIME)
	assert_false(game.was_on_board(game.board.after(move)))


func test_a_mistake_overlooks_the_answer() -> void:
	# The pawn is protected.
	assert_eq(_find("k7/8/2p5/3p4/8/8/8/K2Q4 w - - 0 1", 3, 100), "d1d5")


func test_careless_opponents_play_different_moves() -> void:
	var moves := {}
	for i in 10:
		moves[_find(ChessBoard.START_FEN, 1, 0, 100, i)] = true
	assert_gt(moves.size(), 2)


func test_the_same_seed_gives_the_same_move() -> void:
	var move := _find(ChessBoard.START_FEN, 1, 50, 100, 7)
	assert_eq(_find(ChessBoard.START_FEN, 1, 50, 100, 7), move)


func test_does_not_change_the_game() -> void:
	var game := ChessGame.new()
	var board := game.board
	var moves := game.legal_moves.duplicate()
	ChessEngine.new().find_move(game, _opponent(2), TIME)
	assert_eq(game.board, board)
	assert_eq(game.legal_moves, moves)


func test_a_cancelled_engine_still_returns_a_legal_move() -> void:
	var engine := ChessEngine.new()
	engine.cancel()
	var game := ChessGame.new()
	assert_true(game.play(engine.find_move(game, _opponent(6), TIME)))


func test_thinks_in_a_thread() -> void:
	var engine := ChessEngine.new()
	assert_false(engine.is_thinking())
	assert_null(engine.finish())
	engine.start(_game("k7/8/8/3q4/8/2N5/8/K7 w - - 0 1"), _opponent(1))
	assert_eq(engine.finish().to_uci(), "c3d5")
	assert_false(engine.is_thinking())


func test_the_thinking_time_varies() -> void:
	var times := {}
	var engine := ChessEngine.new()
	engine.random.seed = 1
	var beginner := _tier("beginner")
	for i in 5:
		var msec := engine.start(ChessGame.new(), beginner)
		engine.finish()
		assert_between(msec, beginner.min_thinking_msec, beginner.max_thinking_msec)
		times[msec] = true
	assert_gt(times.size(), 1)


func test_the_only_legal_move_is_quick() -> void:
	var engine := ChessEngine.new()
	var game := _game("k7/8/8/8/8/8/1r6/K7 w - - 0 1")
	assert_eq(game.legal_moves.size(), 1)
	for i in 5:
		assert_eq(engine.start(game, _tier("beginner")), _tier("beginner").min_thinking_msec)
		engine.finish()


func test_the_master_answers_in_time() -> void:
	var game := _game("r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/2NP1N2/PPP2PPP/R1BQK2R b KQkq - 0 5")
	var start := Time.get_ticks_msec()
	var move := ChessEngine.new().find_move(game, _tier("master"), 1000)
	assert_lt(Time.get_ticks_msec() - start, 1500)
	assert_true(game.play(move))


func test_each_tier_is_harder_than_the_one_before() -> void:
	for i in range(1, TIERS.size()):
		var weaker := _tier(TIERS[i - 1])
		var stronger := _tier(TIERS[i])
		assert_gte(stronger.depth, weaker.depth, TIERS[i])
		assert_lte(stronger.mistake_chance, weaker.mistake_chance, TIERS[i])
		assert_lt(stronger.carelessness, weaker.carelessness, TIERS[i])
		assert_gt(stronger.max_thinking_msec, weaker.max_thinking_msec, TIERS[i])
	assert_eq(_tier("master").max_thinking_msec, 5000)


func _tier(tier: String) -> ChessOpponent:
	return load("res://src/chess/opponents/%s.tres" % tier)


func _game(fen: String) -> ChessGame:
	return ChessGame.new(ChessBoard.from_fen(fen))


func _opponent(depth: int, mistake_chance := 0, carelessness := 0) -> ChessOpponent:
	var opponent := ChessOpponent.new()
	opponent.depth = depth
	opponent.mistake_chance = mistake_chance
	opponent.carelessness = carelessness
	return opponent


func _find(
	fen: String, depth: int, mistake_chance := 0, carelessness := 0, random_seed := 1
) -> String:
	var engine := ChessEngine.new()
	engine.random.seed = random_seed
	var opponent := _opponent(depth, mistake_chance, carelessness)
	return engine.find_move(_game(fen), opponent, TIME).to_uci()
