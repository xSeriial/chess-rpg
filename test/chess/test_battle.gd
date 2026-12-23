extends GutTest
## Games on the battle screen, played with real button presses.

const SLIDE := BoardView.SLIDE_TICKS
const NONE: Array[int] = []
const DRAWS := [
	["stalemate", "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1"],
	["insufficient_material", "7k/8/6K1/8/8/8/8/8 w - - 0 1"],
	["fifty_move_rule", "7k/8/6K1/8/8/8/8/R7 w - - 100 90"],
]

var _battle: ChessBattle
var _view: BoardView
var _promotions: ChoiceList
var _box: DialogueBox


func test_shows_the_start_position() -> void:
	_start()
	assert_eq(_view.board, _battle.game.board)
	assert_eq(_view.cursor, ChessMove.square("e2"))
	assert_eq(_status(), "YOUR TURN")
	assert_false(_promotions.visible)


func test_cursor_moves_and_stops_at_the_edge() -> void:
	_start()
	_press(&"pad_up")
	_press(&"pad_left")
	assert_eq(_view.cursor, ChessMove.square("d3"))
	for i in 8:
		_press(&"pad_right")
		_press(&"pad_down")
	assert_eq(_view.cursor, ChessMove.square("h1"))
	for i in 8:
		_press(&"pad_left")
		_press(&"pad_up")
	assert_eq(_view.cursor, ChessMove.square("a8"))


func test_a_shows_the_moves_of_a_piece_and_b_puts_it_back() -> void:
	_start()
	_press(&"button_a")
	assert_eq(_view.highlights, _squares("e2"))
	assert_eq(_view.targets, _squares("e3 e4"))
	_press(&"button_b")
	assert_eq(_view.highlights, NONE)
	assert_eq(_view.targets, NONE)


func test_a_picks_another_piece_but_nothing_without_moves() -> void:
	_start()
	for square: String in ["e4", "e1", "e7"]:
		_press_on(square)
		assert_eq(_view.targets, NONE, square)
	_press_on("e2")
	_press_on("e1")
	assert_eq(_view.highlights, _squares("e2"), "the king cannot move")
	_press_on("d2")
	assert_eq(_view.highlights, _squares("d2"))


func test_the_player_moves_and_the_opponent_answers() -> void:
	_start()
	_press_on("e2")
	_press_on("e4")
	assert_eq(_view.targets, NONE)
	assert_eq(_view.highlights, _squares("e2 e4"))
	assert_eq(_battle.game.board.turn, ChessPiece.Side.WHITE, "still sliding")
	simulate(_battle, SLIDE, 0.0, true)
	assert_eq(_view.board.kind_at(ChessMove.square("e4")), ChessPiece.Kind.PAWN)
	assert_eq(_status(), "THINKING")
	_let_the_opponent_answer()
	assert_eq(_battle.game.board.turn, ChessPiece.Side.WHITE)
	assert_eq(_status(), "YOUR TURN")
	assert_eq(_view.highlights.size(), 2, "the move of the opponent")
	assert_eq(_view.board.side_at(_view.highlights[1]), ChessPiece.Side.BLACK)


func test_buttons_do_nothing_while_the_opponent_moves() -> void:
	_start()
	_press_on("e2")
	_press_on("e4")
	for status: String in ["YOUR TURN", "THINKING", "THINKING"]:
		assert_eq(_status(), status)
		_press(&"button_a")
		_press(&"button_start")
		_press(&"pad_up")
		assert_eq(_view.targets, NONE)
		assert_false(_box.visible)
		assert_eq(_view.cursor, ChessMove.square("e4"))
		simulate(_battle, SLIDE if status == "YOUR TURN" else 1, 0.0, true)


func test_the_opponent_takes_its_time_although_the_move_is_found() -> void:
	var opponent := ChessOpponent.new()
	opponent.min_thinking_msec = 2000
	opponent.max_thinking_msec = 2000
	_start_game(ChessGame.new(ChessBoard.from_fen("k7/8/8/8/8/8/7p/K7 b - - 0 1")), opponent)
	simulate(_battle, 2 * Engine.physics_ticks_per_second - 1, 0.0, true)
	assert_eq(_view.highlights, NONE)
	_let_the_opponent_answer()
	assert_eq(_status().left(9), "YOUR TURN")


func test_leaving_while_the_opponent_thinks_does_not_wait_for_the_move() -> void:
	var game := ChessGame.new()
	game.play(ChessMove.from_uci("e2e4"))
	var start := Time.get_ticks_msec()
	_start_game(game, load("res://src/chess/opponents/master.tres"))
	assert_eq(_status(), "THINKING")
	remove_child(_battle)
	assert_lt(Time.get_ticks_msec() - start, 500)


func test_putting_a_piece_back_marks_the_last_move_again() -> void:
	_start()
	_play("e2", "e4")
	var last_move := _view.highlights
	_press_on("d2")
	_press(&"button_b")
	assert_eq(_view.highlights, last_move)


func test_promotion_asks_for_the_piece() -> void:
	_start("8/P6k/8/8/8/8/8/K7 w - - 0 1")
	_press_on("a7")
	_press_on("a8")
	assert_true(_promotions.visible)
	var screen := Rect2(136, 0, 104, 160)
	assert_true(screen.encloses(_promotions.get_rect()), "next to the board")
	for i in 3:
		_press(&"pad_down")
	assert_eq(_view.cursor, ChessMove.square("a8"), "the pad moves the menu")
	_press(&"button_a")
	assert_false(_promotions.visible)
	simulate(_battle, SLIDE, 0.0, true)
	assert_eq(_view.board.kind_at(ChessMove.square("a8")), ChessPiece.Kind.KNIGHT)


func test_every_promotion_label_fits_its_piece() -> void:
	for i in ChessBoard.PROMOTIONS.size():
		var kind: String = ChessPiece.Kind.find_key(ChessBoard.PROMOTIONS[i])
		assert_eq(ChessBattle.PROMOTION_LABELS[i], kind)


func test_b_cancels_a_promotion() -> void:
	_start("8/P6k/8/8/8/8/8/K7 w - - 0 1")
	_press_on("a7")
	_press_on("a8")
	_press(&"button_b")
	assert_false(_promotions.visible)
	assert_eq(_view.targets, _squares("a8"), "the pawn is still picked")
	simulate(_battle, SLIDE, 0.0, true)
	assert_eq(_battle.game.board.turn, ChessPiece.Side.WHITE)


func test_shows_check() -> void:
	_start("4k3/8/8/8/8/8/8/K3r3 w - - 0 1")
	assert_eq(_status(), "YOUR TURN\nCHECK!")


func test_winning_ends_the_battle_after_the_text() -> void:
	_start("7k/8/6K1/8/8/8/8/R7 w - - 0 1")
	_press_on("a1")
	_press_on("a8")
	simulate(_battle, SLIDE, 0.0, true)
	assert_eq(_status(), "CHECKMATE")
	assert_false(_box.visible, "time to look at the board")
	simulate(_battle, ChessBattle.ENDING_TICKS, 0.0, true)
	_assert_text_and_end(_battle.won)


func test_losing() -> void:
	_start("8/8/8/8/8/6k1/8/r5K1 w - - 0 1")
	assert_eq(_status(), "CHECKMATE")
	simulate(_battle, ChessBattle.ENDING_TICKS, 0.0, true)
	_assert_text_and_end(_battle.lost)


func test_every_draw_has_its_text(draw: Array = use_parameters(DRAWS)) -> void:
	_start(draw[1])
	assert_eq(_status(), "DRAW")
	simulate(_battle, ChessBattle.ENDING_TICKS, 0.0, true)
	_assert_text_and_end(_battle.get(draw[0]))


func test_repetition_has_its_text() -> void:
	var game := ChessGame.new()
	for text: String in ["g1f3", "g8f6", "f3g1", "f6g8", "g1f3", "g8f6", "f3g1", "f6g8"]:
		game.play(ChessMove.from_uci(text))
	_start_game(game)
	simulate(_battle, ChessBattle.ENDING_TICKS, 0.0, true)
	_assert_text_and_end(_battle.threefold_repetition)


func test_start_asks_before_giving_up() -> void:
	_start()
	_press(&"button_start")
	assert_eq(_text(), _battle.give_up.pages[0])
	_press(&"button_a")
	_press(&"button_a")
	assert_false(_box.visible, "NO comes first")
	_press_on("e2")
	assert_eq(_view.targets, _squares("e3 e4"), "the game goes on")
	_press(&"button_start")
	_press(&"button_a")
	_press(&"pad_down")
	_press(&"button_a")
	_assert_text_and_end(_battle.gave_up)


func _start(fen: String = ChessBoard.START_FEN) -> void:
	_start_game(ChessGame.new(ChessBoard.from_fen(fen)))


func _start_game(
	game: ChessGame, opponent: ChessOpponent = load("res://src/chess/opponents/beginner.tres")
) -> void:
	_battle = load("res://src/chess/battle.tscn").instantiate()
	_battle.game = game
	_battle.opponent = opponent
	add_child_autofree(_battle)
	watch_signals(_battle)
	_view = _battle.get_node("Board")
	_promotions = _battle.get_node("Promotions")
	_box = _battle.get_node("DialogueBox")


## Plays a move and lets the opponent answer.
func _play(from: String, to: String) -> void:
	_press_on(from)
	_press_on(to)
	simulate(_battle, SLIDE, 0.0, true)
	_let_the_opponent_answer()


## The engine thinks in a thread, so the number of ticks is not known.
func _let_the_opponent_answer() -> void:
	var end := Time.get_ticks_msec() + 5000
	while _status().begins_with("THINKING") and Time.get_ticks_msec() < end:
		simulate(_battle, 1, 0.0, true)


func _assert_text_and_end(dialogue: Dialogue) -> void:
	assert_true(_box.visible)
	assert_eq(_text(), TextPager.paginate(dialogue.pages)[0])
	assert_signal_not_emitted(_battle, "finished")
	for page in TextPager.paginate(dialogue.pages):
		_press(&"button_a")
		_press(&"button_a")
	assert_signal_emit_count(_battle, "finished", 1)


## Moves the cursor to a square with the pad and presses A.
func _press_on(square: String) -> void:
	var target := ChessMove.square(square)
	var way := Vector2i(target % 8 - _view.cursor % 8, target / 8 - _view.cursor / 8)
	for i in absi(way.x):
		_press(&"pad_right" if way.x > 0 else &"pad_left")
	for i in absi(way.y):
		_press(&"pad_down" if way.y > 0 else &"pad_up")
	assert_eq(_view.cursor, target, square)
	_press(&"button_a")


func _squares(names: String) -> Array[int]:
	var squares: Array[int] = []
	for square in names.split(" "):
		squares.append(ChessMove.square(square))
	return squares


func _status() -> String:
	return (_battle.get_node("Status/Text") as Label).text


func _text() -> String:
	return (_box.get_node("Frame/Text") as Label).text


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
