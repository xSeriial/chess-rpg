extends GutTest

const TIERS := ["beginner", "novice", "club", "expert", "master"]


func test_quick_moves_are_mistakes_more_often() -> void:
	var opponent := _opponent(20)
	assert_eq(opponent.mistake_chance_in(1000), 40)
	assert_eq(opponent.mistake_chance_in(2000), 20)
	assert_eq(opponent.mistake_chance_in(3000), 0)


func test_the_mistake_chance_stays_below_100_percent() -> void:
	assert_eq(_opponent(80).mistake_chance_in(1000), 100)


func test_a_fixed_time_does_not_change_the_mistake_chance() -> void:
	var opponent := _opponent(20)
	opponent.max_thinking_msec = opponent.min_thinking_msec
	assert_eq(opponent.mistake_chance_in(1000), 20)


func test_a_random_colour_is_white_in_half_of_the_games() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 1
	var white := 0
	for i in 1000:
		if ChessOpponent.new().pick_side(random) == ChessPiece.Side.WHITE:
			white += 1
	assert_between(white, 450, 550)


func test_a_fixed_colour_is_always_the_same() -> void:
	var opponent := ChessOpponent.new()
	var random := RandomNumberGenerator.new()
	for i in 20:
		opponent.colour = ChessOpponent.Colour.WHITE
		assert_eq(opponent.pick_side(random), ChessPiece.Side.WHITE)
		opponent.colour = ChessOpponent.Colour.BLACK
		assert_eq(opponent.pick_side(random), ChessPiece.Side.BLACK)


func test_each_tier_is_harder_than_the_one_before() -> void:
	for i in range(1, TIERS.size()):
		var weaker := _load_tier(TIERS[i - 1])
		var stronger := _load_tier(TIERS[i])
		assert_gte(stronger.depth, weaker.depth, TIERS[i])
		assert_lte(stronger.mistake_chance, weaker.mistake_chance, TIERS[i])
		assert_lt(stronger.carelessness, weaker.carelessness, TIERS[i])
		assert_gt(stronger.max_thinking_msec, weaker.max_thinking_msec, TIERS[i])
	assert_eq(_load_tier("master").max_thinking_msec, 5000)


func test_walks_into_a_weakness_before_it_plays_an_own_opening() -> void:
	var opponent := ChessOpponent.new()
	opponent.openings = [_opening("french_defence")]
	opponent.weaknesses = [_opening("italian_game")]
	assert_eq(_opening_moves(opponent, "e2e4"), ["e7e5"])
	assert_eq(_opening_moves(opponent, "d2d4"), [])


func test_knows_every_opening_that_fits() -> void:
	var opponent := ChessOpponent.new()
	opponent.openings = [_opening("french_defence"), _opening("sicilian_defence")]
	assert_eq(_opening_moves(opponent, "e2e4"), ["e7e6", "c7c5"])


func test_is_weakened_for_the_rest_of_the_game() -> void:
	var opponent := ChessOpponent.new()
	opponent.weaknesses = [_opening("queens_gambit")]
	var game := ChessGame.new()
	for text: String in ["d2d4", "d7d5"]:
		game.play(ChessMove.from_uci(text))
		assert_false(opponent.is_weakened(game, ChessPiece.Side.BLACK))
	for text: String in ["c2c4", "e7e6", "b1c3"]:
		game.play(ChessMove.from_uci(text))
		assert_true(opponent.is_weakened(game, ChessPiece.Side.BLACK))


func test_does_not_weaken_itself_with_its_own_moves() -> void:
	var opponent := ChessOpponent.new()
	opponent.weaknesses = [_opening("queens_gambit")]
	assert_eq(_opening_moves(opponent), [], "does not play it for the player")
	var game := ChessGame.new()
	for text: String in ["d2d4", "d7d5", "c2c4"]:
		game.play(ChessMove.from_uci(text))
	assert_false(opponent.is_weakened(game, ChessPiece.Side.WHITE))


func test_walks_into_a_black_opening_as_white() -> void:
	var opponent := ChessOpponent.new()
	opponent.openings = [_opening("london_system")]
	opponent.weaknesses = [_opening("sicilian_defence")]
	assert_eq(_opening_moves(opponent), ["e2e4"])
	assert_eq(_opening_moves(opponent, "e2e4 c7c5"), ["g1f3"])
	assert_eq(_opening_moves(opponent, "e2e4"), [], "a black opening of the player")


func test_plays_an_opening_only_with_its_side() -> void:
	var opponent := ChessOpponent.new()
	opponent.openings = [_opening("italian_game"), _opening("french_defence")]
	assert_eq(_opening_moves(opponent), ["e2e4"])
	assert_eq(_opening_moves(opponent, "e2e4"), ["e7e6"])


func test_tiers_with_a_weakness_have_one_for_each_colour() -> void:
	for tier: String in TIERS:
		var sides := {}
		for opening in _load_tier(tier).weaknesses:
			sides[opening.side] = true
		assert_eq(sides.size(), 0 if tier == "master" else 2, tier)


func test_every_tier_with_a_weakness_says_a_short_line() -> void:
	for tier: String in TIERS:
		var opponent := _load_tier(tier)
		assert_eq(opponent.weakness_text != "", opponent.weaknesses.size() > 0, tier)
		assert_lte(TextPager.paginate([opponent.weakness_text]).size(), 1, tier)


func test_strong_tiers_have_openings_for_both_colours() -> void:
	for tier: String in ["club", "expert", "master"]:
		var sides := {}
		for opening in _load_tier(tier).openings:
			sides[opening.side] = true
		assert_eq(sides.size(), 2, tier)


func test_weakened_opponents_play_worse() -> void:
	for tier: String in TIERS:
		var opponent := _load_tier(tier)
		var before := opponent.mistake_chance
		var weak := opponent.weakened()
		assert_lte(weak.depth, opponent.depth, tier)
		assert_gt(weak.mistake_chance, opponent.mistake_chance, tier)
		assert_gt(weak.carelessness, opponent.carelessness, tier)
		assert_eq(opponent.mistake_chance, before, "the file stays the same")


func test_the_player_can_reach_every_opening_of_the_tiers() -> void:
	for tier: String in TIERS:
		var opponent := _load_tier(tier)
		for opening in opponent.openings + opponent.weaknesses:
			var opponent_side := opening.side
			if opening in opponent.weaknesses:
				opponent_side = ChessPiece.opponent(opening.side)
			var board := ChessBoard.from_fen()
			for text in opening.moves.split(" "):
				var move := ChessMove.from_uci(text)
				if board.turn == opponent_side:
					assert_true(opponent.opening_moves(board).any(move.equals), opening.title)
				board = board.after(move)


func _load_tier(tier: String) -> ChessOpponent:
	return load("res://src/chess/opponents/%s.tres" % tier)


func _opening(file: String) -> ChessOpening:
	return load("res://src/chess/openings/%s.tres" % file)


func _opening_moves(opponent: ChessOpponent, moves := "") -> Array:
	var board := ChessBoard.from_fen()
	for text in moves.split(" ", false):
		board = board.after(ChessMove.from_uci(text))
	return opponent.opening_moves(board).map(func(move: ChessMove) -> String: return move.to_uci())


func _opponent(mistake_chance: int) -> ChessOpponent:
	var opponent := ChessOpponent.new()
	opponent.mistake_chance = mistake_chance
	opponent.min_thinking_msec = 1000
	opponent.max_thinking_msec = 3000
	return opponent
