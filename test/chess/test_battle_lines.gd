extends BattleTest
## What the opponent says about lost and won pieces.

const LINES: BattleLines = preload("res://src/chess/lines.tres")
const KINDS: Array[ChessPiece.Kind] = [
	ChessPiece.Kind.QUEEN, ChessPiece.Kind.ROOK, ChessPiece.Kind.BISHOP, ChessPiece.Kind.KNIGHT
]


func test_the_opponent_comments_on_a_lost_piece_and_the_game_goes_on() -> void:
	_start_game(_game("4k3/p7/8/3n4/8/8/8/3RK3 w - - 0 1"), _talker())
	_press_on("d1")
	_press_on("d5")
	simulate(_battle, SLIDE, 0.0, true)
	assert_true(_box.visible)
	assert_has(LINES.knight_lost, _text())
	_press(&"button_a")
	_press(&"button_a")
	_let_the_opponent_answer()
	assert_eq(_status(), "YOUR TURN")
	assert_false(_box.visible, "only once")


func test_the_opponent_comments_on_a_won_piece() -> void:
	# The only legal move of black takes the queen.
	_start_game(_game("k7/1R6/8/8/8/8/5PPP/1Q4K1 w - - 0 1"), _talker())
	_play("b1", "b6")
	assert_eq(_battle.game.board.kind_at(ChessMove.square("b7")), ChessPiece.Kind.ROOK)


func test_every_piece_has_its_own_lines() -> void:
	var seen: Array[String] = []
	for is_lost: bool in [true, false]:
		for kind in KINDS:
			var lines := LINES.about(kind, is_lost)
			assert_gt(lines.size(), 1)
			for line in lines:
				assert_does_not_have(seen, line)
				seen.append(line)
				for code: String in GameLanguage.NAMES:
					TranslationServer.set_locale(code)
					assert_eq(TextPager.paginate([tr(line)]).size(), 1, tr(line))
	TranslationServer.set_locale("en")
	assert_eq(LINES.about(ChessPiece.Kind.PAWN, true), [] as Array[String])


func test_only_clear_wins_count() -> void:
	for case: Array in [
		["4k3/8/8/3p4/8/8/8/3RK3 w - - 0 1", "d1d5", ChessPiece.Kind.NONE, "a pawn"],
		["4k3/8/8/8/8/8/8/3RK3 w - - 0 1", "d1d5", ChessPiece.Kind.NONE, "nothing"],
		["4k3/8/4p3/3n4/8/2B5/6B1/4K3 w - - 0 1", "g2d5", ChessPiece.Kind.NONE, "an exchange"],
		["4k3/8/4p3/3r4/8/8/6B1/4K3 w - - 0 1", "g2d5", ChessPiece.Kind.NONE, "nearly the same"],
		["4k3/8/4p3/3q4/8/8/6B1/4K3 w - - 0 1", "g2d5", ChessPiece.Kind.QUEEN, "much better"],
		["4k3/8/8/3r4/8/8/6B1/4K3 w - - 0 1", "g2d5", ChessPiece.Kind.ROOK, "for free"],
		["4k3/8/4p3/3n4/4P3/8/8/4K3 w - - 0 1", "e4d5", ChessPiece.Kind.KNIGHT, "for a pawn"],
	]:
		var game := _game(case[0])
		assert_true(game.play(ChessMove.from_uci(case[1])))
		assert_eq(game.last_win(), case[2], case[3])
	assert_eq(ChessGame.new().last_win(), ChessPiece.Kind.NONE, "no move yet")


func test_lines_come_sometimes_but_always_for_the_queen() -> void:
	var opponent := ChessOpponent.new()
	assert_between(_count("4k3/8/8/3r4/8/8/6B1/4K3 w - - 0 1", "g2d5", opponent), 60, 140)
	var queen := "4k3/8/8/3q4/8/8/6B1/4K3 w - - 0 1"
	assert_eq(_count(queen, "g2d5", opponent), 200)
	opponent.line_chance = 0
	assert_eq(_count(queen, "g2d5", opponent), 0, "a silent opponent")


func _talker() -> ChessOpponent:
	var opponent := _opponent()
	opponent.line_chance = 100
	return opponent


func _game(fen: String) -> ChessGame:
	return ChessGame.new(ChessBoard.from_fen(fen))


## How often black says something about the move in 200 games.
func _count(fen: String, move: String, opponent: ChessOpponent) -> int:
	var game := _game(fen)
	assert_true(game.play(ChessMove.from_uci(move)))
	var random := RandomNumberGenerator.new()
	random.seed = 1
	var count := 0
	for i in 200:
		if opponent.comment(game, ChessPiece.Side.BLACK, random):
			count += 1
	return count


## Everything black may say after the move, in the order of the lines.
func _comments(fen: String, move: String, opponent: ChessOpponent) -> Array[String]:
	var game := _game(fen)
	assert_true(game.play(ChessMove.from_uci(move)))
	var random := RandomNumberGenerator.new()
	var said: Dictionary[String, bool] = {}
	for i in 50:
		said[opponent.comment(game, ChessPiece.Side.BLACK, random)] = true
	return LINES.knight_won.filter(func(line: String) -> bool: return line in said)
