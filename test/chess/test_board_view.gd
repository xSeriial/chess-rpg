extends GutTest

var _view: BoardView


func before_each() -> void:
	_view = BoardView.new()
	_view.squares = load("res://assets/boards/classic.png")
	_view.pieces = load("res://assets/pieces/classic.png")
	_view.markers = load("res://assets/ui/board_markers.png")
	_view.board = ChessBoard.from_fen()
	add_child_autofree(_view)
	watch_signals(_view)


func test_white_is_at_the_bottom() -> void:
	assert_eq(_view.piece_position(ChessMove.square("a8")), Vector2i(0, 0))
	assert_eq(_view.piece_position(ChessMove.square("h1")), Vector2i(112, 112))


func test_a_piece_slides_to_its_target() -> void:
	var from := ChessMove.square("g1")
	_view.slide(ChessMove.from_uci("g1f3"))
	assert_eq(_view.piece_position(from), Vector2i(96, 112))
	simulate(_view, BoardView.SLIDE_TICKS / 2, 0.0, true)
	assert_eq(_view.piece_position(from), Vector2i(88, 96))
	assert_eq(_view.piece_position(ChessMove.square("e2")), Vector2i(64, 96), "others stay")
	assert_signal_not_emitted(_view, "slid")
	simulate(_view, BoardView.SLIDE_TICKS / 2, 0.0, true)
	assert_signal_emit_count(_view, "slid", 1)
	assert_false(_view.is_physics_processing())


func test_the_board_can_be_turned_around() -> void:
	_view.bottom_side = ChessPiece.Side.BLACK
	assert_eq(_view.piece_position(ChessMove.square("h1")), Vector2i(0, 0))
	assert_eq(_view.piece_position(ChessMove.square("a8")), Vector2i(112, 112))
	assert_eq(_view.piece_position(ChessMove.square("e8")), Vector2i(48, 112))


func test_every_cell_leads_back_to_its_square() -> void:
	for side: ChessPiece.Side in [ChessPiece.Side.WHITE, ChessPiece.Side.BLACK]:
		_view.bottom_side = side
		for square in 64:
			assert_eq(_view.square_at(_view.cell_of(square)), square)


func test_a_piece_slides_on_the_turned_board() -> void:
	_view.bottom_side = ChessPiece.Side.BLACK
	var from := ChessMove.square("g8")
	_view.slide(ChessMove.from_uci("g8f6"))
	assert_eq(_view.piece_position(from), Vector2i(16, 112))
	simulate(_view, BoardView.SLIDE_TICKS / 2, 0.0, true)
	assert_eq(_view.piece_position(from), Vector2i(24, 96))
