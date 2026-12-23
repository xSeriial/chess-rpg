extends GutTest

const KNIGHTS_OUT_AND_BACK := "g1f3 g8f6 f3g1 f6g8"


func test_checkmate_has_a_winner() -> void:
	var game := ChessGame.new()
	_play(game, "f2f3 e7e5 g2g4")
	assert_eq(game.result, ChessGame.Result.ONGOING)
	_play(game, "d8h4")
	assert_eq(game.result, ChessGame.Result.CHECKMATE)
	assert_eq(game.winner(), ChessPiece.Side.BLACK)


func test_stalemate() -> void:
	var game := _game("7k/8/8/6Q1/8/8/8/K7 w - - 0 1")
	_play(game, "g5g6")
	assert_eq(game.result, ChessGame.Result.STALEMATE)


func test_insufficient_material_after_a_capture() -> void:
	var game := _game("4k3/8/8/8/8/8/4r3/4K3 w - - 0 1")
	_play(game, "e1e2")
	assert_eq(game.result, ChessGame.Result.INSUFFICIENT_MATERIAL)


func test_threefold_repetition() -> void:
	var game := ChessGame.new()
	_play(game, KNIGHTS_OUT_AND_BACK)
	_play(game, "g1f3 g8f6 f3g1")
	assert_eq(game.result, ChessGame.Result.ONGOING)
	_play(game, "f6g8")
	assert_eq(game.result, ChessGame.Result.THREEFOLD_REPETITION)


func test_lost_castling_rights_are_a_new_position() -> void:
	var game := _game("4k3/p7/8/8/8/8/P7/4K2R w K - 0 1")
	_play(game, "h1g1 e8d8 g1h1 d8e8 h1g1 e8d8 g1h1 d8e8")
	assert_eq(game.result, ChessGame.Result.ONGOING)
	_play(game, "h1g1")
	assert_eq(game.result, ChessGame.Result.THREEFOLD_REPETITION)


func test_fifty_move_rule() -> void:
	var game := _game("4k3/8/8/8/8/8/8/R3K3 w - - 98 80")
	_play(game, "a1a2")
	assert_eq(game.result, ChessGame.Result.ONGOING)
	_play(game, "e8e7")
	assert_eq(game.result, ChessGame.Result.FIFTY_MOVE_RULE)


func test_captures_and_pawn_moves_restart_the_fifty_moves() -> void:
	for text: String in ["a2a3", "h1h8"]:
		var game := _game("4k2r/8/8/8/8/8/P7/4K2R w - - 99 80")
		_play(game, text)
		assert_eq(game.result, ChessGame.Result.ONGOING, text)
		assert_eq(game.board.quiet_moves, 0, text)


func test_checkmate_comes_before_the_fifty_move_rule() -> void:
	var game := _game("7k/8/6K1/8/8/8/8/R7 w - - 99 80")
	_play(game, "a1a8")
	assert_eq(game.result, ChessGame.Result.CHECKMATE)
	assert_eq(game.winner(), ChessPiece.Side.WHITE)


func test_rejects_illegal_moves() -> void:
	var game := ChessGame.new()
	var start := game.board
	assert_false(game.play(ChessMove.from_uci("e2e5")))
	assert_false(game.play(ChessMove.from_uci("e7e5")), "not the turn of black")
	assert_same(game.board, start)


func test_a_promotion_needs_a_piece() -> void:
	var game := _game("7k/P7/8/8/8/8/8/K7 w - - 0 1")
	assert_false(game.play(ChessMove.from_uci("a7a8")))
	assert_true(game.play(ChessMove.from_uci("a7a8q")))


func test_no_moves_after_the_end() -> void:
	var game := ChessGame.new()
	_play(game, KNIGHTS_OUT_AND_BACK)
	_play(game, KNIGHTS_OUT_AND_BACK)
	assert_false(game.play(ChessMove.from_uci("e2e4")))


func test_takes_back_moves_and_the_result() -> void:
	var game := ChessGame.new()
	assert_false(game.take_back())
	var start := game.board
	_play(game, "f2f3 e7e5 g2g4 d8h4")
	assert_true(game.take_back())
	assert_eq(game.result, ChessGame.Result.ONGOING)
	assert_eq(game.board.turn, ChessPiece.Side.BLACK)
	for i in 3:
		assert_true(game.take_back())
	assert_same(game.board, start)


func _game(fen: String) -> ChessGame:
	return ChessGame.new(ChessBoard.from_fen(fen))


func _play(game: ChessGame, moves: String) -> void:
	for text in moves.split(" "):
		assert_true(game.play(ChessMove.from_uci(text)), text)


func test_knows_which_positions_were_on_the_board() -> void:
	var game := ChessGame.new()
	var start := game.board
	var other := start.after(ChessMove.from_uci("d2d4"))
	game.play(ChessMove.from_uci("e2e4"))
	assert_true(game.was_on_board(start))
	assert_true(game.was_on_board(game.board))
	assert_false(game.was_on_board(other))
