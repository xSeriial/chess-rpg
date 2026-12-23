extends GutTest


func test_the_start_position_is_equal() -> void:
	assert_eq(_evaluate(ChessBoard.START_FEN), 0)


func test_counts_for_the_side_to_move() -> void:
	assert_gt(_evaluate("k7/8/8/8/8/8/8/KQ6 w - - 0 1"), 800)
	assert_lt(_evaluate("k7/8/8/8/8/8/8/KQ6 b - - 0 1"), -800)


func test_both_sides_are_judged_the_same() -> void:
	var white := _evaluate("4k3/8/2n5/8/3PP3/5N2/8/4K2R w - - 0 1")
	var black := _evaluate("4k2r/8/5n2/3pp3/8/2N5/8/4K3 b - - 0 1")
	assert_eq(white, black)


func test_pieces_belong_in_the_centre() -> void:
	assert_gt(_evaluate("k7/8/8/8/3N4/8/8/K7 w - - 0 1"), _evaluate("k7/8/8/8/8/8/8/K6N w - - 0 1"))


func test_the_king_hides_until_the_endgame() -> void:
	assert_gt(_evaluate("k7/8/8/8/8/8/8/6K1 w - - 0 1"), -100)
	assert_gt(_evaluate("k7/8/8/8/3K4/8/8/8 w - - 0 1"), _evaluate("k7/8/8/8/8/8/8/6K1 w - - 0 1"))
	var pieces := "qrr1k3/8/8/8/%s w - - 0 1"
	assert_lt(_evaluate(pieces % "3K4/8/8/QRR5"), _evaluate(pieces % "8/8/8/QRR3K1"))


func _evaluate(fen: String) -> int:
	return ChessEvaluation.evaluate(ChessBoard.from_fen(fen))
