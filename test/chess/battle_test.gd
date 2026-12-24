@abstract class_name BattleTest
extends GutTest
## Helpers for games on the battle screen, played with real button presses.

const SLIDE := BoardView.SLIDE_TICKS
const NONE: Array[int] = []

var _battle: ChessBattle
var _view: BoardView
var _promotions: ChoiceList
var _box: DialogueBox


func _start(fen: String = ChessBoard.START_FEN) -> void:
	_start_game(ChessGame.new(ChessBoard.from_fen(fen)))


func _start_as_black(fen: String = ChessBoard.START_FEN) -> void:
	var opponent := _tier("beginner", ChessOpponent.Colour.WHITE)
	_start_game(ChessGame.new(ChessBoard.from_fen(fen)), opponent)


## The player is white unless the opponent has another colour.
func _start_game(
	game: ChessGame, opponent: ChessOpponent = _tier("beginner", ChessOpponent.Colour.BLACK)
) -> void:
	_battle = load("res://src/chess/battle.tscn").instantiate()
	_battle.game = game
	_battle.opponent = opponent
	add_child_autofree(_battle)
	watch_signals(_battle)
	_view = _battle.get_node("Board")
	_promotions = _battle.get_node("Promotions")
	_box = _battle.get_node("DialogueBox")


func _tier(tier: String, colour: ChessOpponent.Colour) -> ChessOpponent:
	var opponent: ChessOpponent = load("res://src/chess/opponents/%s.tres" % tier).duplicate()
	opponent.colour = colour
	opponent.line_chance = 0
	opponent.max_resign_chance = 0
	return opponent


func _opponent() -> ChessOpponent:
	var opponent := ChessOpponent.new()
	opponent.colour = ChessOpponent.Colour.BLACK
	opponent.line_chance = 0
	opponent.max_resign_chance = 0
	return opponent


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
	assert_signal_emitted_with_parameters(_battle, "finished", [dialogue == _battle.won])


## Moves the cursor to a square with the pad and presses A.
func _press_on(square: String) -> void:
	var target := ChessMove.square(square)
	var way := _view.cell_of(target) - _view.cell_of(_view.cursor)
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
