extends GutTest

const FOLDER := "res://src/chess/openings/"


func test_all_openings_have_a_title_and_legal_moves() -> void:
	var files := ResourceLoader.list_directory(FOLDER)
	assert_gt(files.size(), 0)
	for file in files:
		var opening: ChessOpening = load(FOLDER + file)
		assert_ne(opening.title, "", file)
		var game := _play(opening.moves)
		assert_true(opening.was_played(game), file)
		assert_ne(game.board.turn, opening.side, "%s ends with its own side" % file)


func test_follows_the_moves_to_the_end() -> void:
	var opening := _opening("e2e4 e7e5 g1f3")
	assert_eq(opening.next_move(ChessBoard.from_fen()).to_uci(), "e2e4")
	assert_eq(opening.next_move(_play("e2e4").board).to_uci(), "e7e5")
	assert_eq(opening.next_move(_play("e2e4 e7e5").board).to_uci(), "g1f3")
	assert_null(opening.next_move(_play("e2e4 e7e5 g1f3").board))
	assert_null(opening.next_move(_play("d2d4").board))


func test_the_order_of_the_moves_does_not_matter() -> void:
	var opening := _opening("d2d4 d7d5 g1f3 g8f6 c1f4")
	var game := _play("g1f3 g8f6 d2d4 d7d5")
	assert_eq(opening.next_move(game.board).to_uci(), "c1f4")


func test_was_played_only_after_the_last_move() -> void:
	var opening := _opening("e2e4 e7e5 g1f3")
	assert_false(opening.was_played(_play("e2e4 e7e5")))
	assert_true(opening.was_played(_play("e2e4 e7e5 g1f3 b8c6")))
	assert_false(opening.was_played(_play("e2e4 e7e5 f1c4 b8c6")))


func _opening(moves: String) -> ChessOpening:
	var opening := ChessOpening.new()
	opening.moves = moves
	return opening


func _play(moves: String) -> ChessGame:
	var game := ChessGame.new()
	for text in moves.split(" "):
		assert_true(game.play(ChessMove.from_uci(text)), text)
	return game
