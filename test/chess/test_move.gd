extends GutTest


func test_square_numbers() -> void:
	assert_eq(ChessMove.square("a8"), 0)
	assert_eq(ChessMove.square("h8"), 7)
	assert_eq(ChessMove.square("h1"), 63)
	for number in 64:
		assert_eq(ChessMove.square(ChessMove.square_name(number)), number)


func test_reads_and_writes_the_engine_notation() -> void:
	for text: String in ["e2e4", "e7e8q", "a2a1r", "b7c8b", "h7h8n"]:
		assert_eq(ChessMove.from_uci(text).to_uci(), text)


func test_moves_with_the_same_content_are_equal() -> void:
	var move := ChessMove.from_uci("e7e8q")
	assert_true(move.equals(ChessMove.from_uci("e7e8q")))
	for text: String in ["e7e8n", "e7d8q", "d7e8q"]:
		assert_false(move.equals(ChessMove.from_uci(text)), text)
