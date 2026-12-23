extends GutTest
## How the engine plays for an opponent: its time, openings and weaknesses.

const TIME := 1500


func test_the_thinking_time_varies() -> void:
	var times := {}
	var engine := ChessEngine.new()
	engine.random.seed = 1
	var beginner := _tier("beginner")
	# Not part of an opening.
	var game := ChessGame.new()
	game.play(ChessMove.from_uci("a2a3"))
	for i in 5:
		var msec := engine.start(game, beginner)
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


func test_plays_its_opening_quickly_and_without_mistakes() -> void:
	var opponent := _opponent(1, 100)
	opponent.min_thinking_msec = 500
	opponent.openings = [load("res://src/chess/openings/french_defence.tres")]
	var game := ChessGame.new()
	for texts: Array in [["e2e4", "e7e6"], ["d2d4", "d7d5"], ["b1c3", "g8f6"]]:
		game.play(ChessMove.from_uci(texts[0]))
		var engine := ChessEngine.new()
		assert_eq(engine.start(game, opponent), 500)
		var move := engine.finish()
		assert_eq(move.to_uci(), texts[1])
		game.play(move)


func test_plays_worse_after_a_weakness() -> void:
	# The queen can take a protected bishop. With the weakness every move is a mistake.
	var opening := ChessOpening.new()
	opening.moves = "d2d4 e7e6 a2a3 d8g5 g1f3"
	var strong := _opponent(2, 75)
	var weak := _opponent(2, 75)
	weak.weaknesses = [opening]
	var game := ChessGame.new()
	for text in opening.moves.split(" "):
		game.play(ChessMove.from_uci(text))
	assert_eq(_moves(game, weak), ["g5c1"])
	assert_gt(_moves(game, strong).size(), 1)


func _moves(game: ChessGame, opponent: ChessOpponent) -> Array:
	var moves := {}
	for i in 12:
		var engine := ChessEngine.new()
		engine.random.seed = i
		moves[engine.find_move(game, opponent, TIME).to_uci()] = true
	return moves.keys()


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
