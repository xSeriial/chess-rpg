extends GutTest
## Perft counts all move sequences of a length. The expected numbers are published on
## https://www.chessprogramming.org/Perft_Results.

const PERFT := [
	["start position", ChessBoard.START_FEN, [20, 400, 8902]],
	[
		"castling, pins and en passant",
		"r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1",
		[48, 2039, 97862],
	],
	["rook endgame", "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", [14, 191, 2812]],
	[
		"promotions",
		"r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1",
		[6, 264, 9467],
	],
	[
		"promotion by capture",
		"rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8",
		[44, 1486],
	],
	[
		"middlegame",
		"r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10",
		[46, 2079],
	],
]


func test_perft_counts() -> void:
	for row: Array in PERFT:
		var board := ChessBoard.from_fen(row[1])
		var expected: Array = row[2]
		for i in expected.size():
			assert_eq(_perft(board, i + 1), expected[i], "%s, depth %d" % [row[0], i + 1])


func test_reads_the_start_position() -> void:
	var board := ChessBoard.from_fen()
	assert_eq(board.turn, ChessPiece.Side.WHITE)
	assert_eq(board.kind_at(ChessMove.square("e1")), ChessPiece.Kind.KING)
	assert_eq(board.side_at(ChessMove.square("e1")), ChessPiece.Side.WHITE)
	assert_eq(board.kind_at(ChessMove.square("d8")), ChessPiece.Kind.QUEEN)
	assert_eq(board.side_at(ChessMove.square("d8")), ChessPiece.Side.BLACK)
	assert_eq(board.kind_at(ChessMove.square("e4")), ChessPiece.Kind.NONE)


func test_a_move_does_not_change_the_old_board() -> void:
	var board := ChessBoard.from_fen()
	var next := board.after(ChessMove.from_uci("e2e4"))
	assert_eq(board.kind_at(ChessMove.square("e2")), ChessPiece.Kind.PAWN)
	assert_eq(next.kind_at(ChessMove.square("e2")), ChessPiece.Kind.NONE)
	assert_eq(next.kind_at(ChessMove.square("e4")), ChessPiece.Kind.PAWN)
	assert_eq(next.turn, ChessPiece.Side.BLACK)


func test_castling_moves_the_rook() -> void:
	var board := ChessBoard.from_fen("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
	var short := board.after(ChessMove.from_uci("e1g1"))
	assert_eq(short.kind_at(ChessMove.square("f1")), ChessPiece.Kind.ROOK)
	assert_eq(short.kind_at(ChessMove.square("h1")), ChessPiece.Kind.NONE)
	var long := short.after(ChessMove.from_uci("e8c8"))
	assert_eq(long.kind_at(ChessMove.square("d8")), ChessPiece.Kind.ROOK)
	assert_eq(long.kind_at(ChessMove.square("a8")), ChessPiece.Kind.NONE)


func test_no_castling_through_or_out_of_check() -> void:
	assert_does_not_have(_moves("4k3/8/8/8/8/8/5r2/4K2R w K - 0 1"), "e1g1")
	assert_does_not_have(_moves("4kr2/8/8/8/8/8/8/4K2R w K - 0 1"), "e1g1")
	assert_does_not_have(_moves("k3r3/8/8/8/8/8/8/4K2R w K - 0 1"), "e1g1")
	assert_has(_moves("kr6/8/8/8/8/8/8/R3K3 w Q - 0 1"), "e1c1", "only the rook is attacked")


func test_en_passant_removes_the_pawn() -> void:
	var board := ChessBoard.from_fen("4k3/3p4/8/4P3/8/8/8/4K3 b - - 0 1")
	board = board.after(ChessMove.from_uci("d7d5"))
	assert_has(_names(board), "e5d6")
	board = board.after(ChessMove.from_uci("e5d6"))
	assert_eq(board.kind_at(ChessMove.square("d5")), ChessPiece.Kind.NONE)


func test_promotes_to_four_pieces() -> void:
	var board := ChessBoard.from_fen("7k/P7/8/8/8/8/8/K7 w - - 0 1")
	for text: String in ["a7a8q", "a7a8r", "a7a8b", "a7a8n"]:
		assert_has(_names(board), text)
	board = board.after(ChessMove.from_uci("a7a8n"))
	assert_eq(board.kind_at(ChessMove.square("a8")), ChessPiece.Kind.KNIGHT)
	assert_eq(board.side_at(ChessMove.square("a8")), ChessPiece.Side.WHITE)


func test_check() -> void:
	assert_false(ChessBoard.from_fen().is_check())
	assert_true(ChessBoard.from_fen("4k3/8/8/8/8/8/8/K3R3 b - - 0 1").is_check())


func test_insufficient_material() -> void:
	for pieces: String in ["4k3/8/8/8/8/8/8/4K3", "4k3/8/8/8/8/8/8/4KN2", "4kb2/8/8/8/8/8/8/4K3"]:
		assert_true(ChessBoard.from_fen(pieces + " w - - 0 1").is_insufficient_material(), pieces)
	# f8 and c1 are both dark.
	var same_colour := "4kb2/8/8/8/8/8/8/2B1K3 w - - 0 1"
	assert_true(ChessBoard.from_fen(same_colour).is_insufficient_material())


func test_sufficient_material() -> void:
	for pieces: String in [
		"4k3/8/8/8/8/8/4P3/4K3",
		"4k3/8/8/8/8/8/8/R3K3",
		"4k3/8/8/8/8/8/8/3QK3",
		"4k3/8/8/8/8/8/8/2B1KB2",
		"4kb2/8/8/8/8/8/8/4KB2",
		"4k3/8/8/8/8/8/8/2B1K1N1",
		"4k1n1/8/8/8/8/8/8/4K1N1",
	]:
		assert_false(ChessBoard.from_fen(pieces + " w - - 0 1").is_insufficient_material(), pieces)


func test_same_position_compares_the_possible_moves() -> void:
	var castling := "r3k2r/8/8/8/8/8/8/R3K2R w %s 0 1"
	var board := ChessBoard.from_fen(castling % "KQkq -")
	assert_true(board.is_same_position(ChessBoard.from_fen(castling % "KQkq -")))
	assert_false(board.is_same_position(ChessBoard.from_fen(castling % "Qkq -")))
	assert_false(
		board.is_same_position(ChessBoard.from_fen("r3k2r/8/8/8/8/8/8/R3K2R b KQkq - 0 1"))
	)


func test_same_position_ignores_en_passant_that_nobody_can_play() -> void:
	var useless := "4k3/8/8/8/4P3/8/8/4K3 b - %s 0 1"
	assert_true(
		ChessBoard.from_fen(useless % "e3").is_same_position(ChessBoard.from_fen(useless % "-"))
	)
	var useful := "4k3/8/8/8/3pP3/8/8/4K3 b - %s 0 1"
	assert_false(
		ChessBoard.from_fen(useful % "e3").is_same_position(ChessBoard.from_fen(useful % "-"))
	)


func _perft(board: ChessBoard, depth: int) -> int:
	var moves := board.legal_moves()
	if depth == 1:
		return moves.size()
	var count := 0
	for move in moves:
		count += _perft(board.after(move), depth - 1)
	return count


func _moves(fen: String) -> Array[String]:
	return _names(ChessBoard.from_fen(fen))


func test_passing_only_changes_the_turn() -> void:
	var board := ChessBoard.from_fen("4k3/8/8/3pP3/8/8/8/4K2R w K d6 0 1")
	var next := board.after_passing()
	assert_eq(next.turn, ChessPiece.Side.BLACK)
	assert_eq(next.pieces(), board.pieces())
	var moves := next.after_passing().legal_moves().map(
		func(move: ChessMove) -> String: return move.to_uci()
	)
	assert_has(moves, "e1g1", "castling is still allowed")
	assert_does_not_have(moves, "e5d6", "too late to capture in passing")


func _names(board: ChessBoard) -> Array[String]:
	var names: Array[String] = []
	for move in board.legal_moves():
		names.append(move.to_uci())
	return names


func test_counts_the_pieces_that_reach_a_square() -> void:
	for case: Array in [
		["4k3/8/8/3p4/8/8/8/3RK3", "d5", 1, 0, "a rook"],
		["4k3/8/8/3p4/8/8/3R4/3RK3", "d5", 2, 0, "two rooks in a line"],
		["4k3/8/8/3p4/8/3B4/8/3RK3", "d5", 0, 0, "a bishop in the way"],
		["4k3/8/8/3p4/8/3p4/8/3RK3", "d5", 0, 0, "the other side in the way"],
		["4k3/8/2p5/3p4/4P3/8/6B1/4K3", "d5", 2, 1, "a bishop behind a pawn"],
		["4k3/8/8/3p4/8/5P2/6B1/4K3", "d5", 0, 0, "a pawn that is not next to it"],
		["4k3/8/8/8/3p4/3P4/8/4K3", "d4", 0, 0, "a pawn does not take ahead"],
		["4k3/8/8/3p4/3K4/3R4/8/8", "d5", 1, 0, "nothing goes through a king"],
		["4k3/8/5n2/3p4/8/2N5/8/4K3", "d5", 1, 1, "knights"],
		["4k3/8/8/8/8/8/8/4K3", "e7", 0, 1, "an empty square"],
		["4k3/8/8/8/8/8/8/4K3", "e8", 0, 0, "a king does not defend itself"],
	]:
		var board := ChessBoard.from_fen(case[0] + " w - - 0 1")
		var square := ChessMove.square(case[1])
		assert_eq(board.count_attackers(square, ChessPiece.Side.WHITE), case[2], case[4])
		assert_eq(board.count_attackers(square, ChessPiece.Side.BLACK), case[3], case[4])
