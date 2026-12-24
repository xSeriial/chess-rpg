class_name ChessLesson
extends CanvasLayer
## A teacher plays an opening move by move. Then the player repeats the moves of their side.

## The lesson is over or was stopped.
signal finished

enum State { TALKING, WAITING, SLIDING, CHOOSING }

## A short break before the teacher moves a piece.
const WAITING_TICKS := 20

## {opening} stands for the name of the opening in all texts.
@export var intro: Dialogue
@export var your_turn: Dialogue
@export var wrong_move: Dialogue
@export var done: Dialogue
## The last choice stops the lesson.
@export var stop: Dialogue

## Must be set before the lesson enters the tree.
var lesson: OpeningLesson

var _state := State.TALKING
var _game: ChessGame
var _moves: Array[ChessMove] = []
var _index := 0
var _is_repeating := false
var _is_over := false
var _ticks := 0
var _input: BoardInput
## The text in the box, and the one that comes back when the player does not stop the lesson.
var _dialogue: Dialogue
var _interrupted: Dialogue

@onready var _view: BoardView = $Board
@onready var _status: Label = $Status/Text
@onready var _box: DialogueBox = $DialogueBox


func _ready() -> void:
	set_physics_process(false)
	for text in lesson.opening.moves.split(" "):
		_moves.append(ChessMove.from_uci(text))
	_view.slid.connect(_on_slid)
	_box.chosen.connect(_on_chosen)
	_box.finished.connect(_on_dialogue_finished)
	_start_game()
	_talk(intro)


func _physics_process(_delta: float) -> void:
	_ticks -= 1
	if _ticks == 0:
		set_physics_process(false)
		_play_next_move()


func _unhandled_input(event: InputEvent) -> void:
	if _is_over or _state not in [State.TALKING, State.CHOOSING]:
		return
	if Input.is_action_just_pressed_by_event(&"button_start", event):
		_ask_to_stop()
	elif _state == State.CHOOSING:
		_input.handle(event)


func _start_game() -> void:
	_index = 0
	_game = ChessGame.new()
	_view.board = _game.board
	_input = BoardInput.new(_view, _game, lesson.opening.side)
	_input.move_chosen.connect(_on_move_chosen)
	_input.pick(ChessBoard.NO_SQUARE)


## Goes on after a text or a move.
func _next_turn() -> void:
	if _index == _moves.size():
		if _is_repeating:
			_is_over = true
			_talk(done, [lesson.tip])
		else:
			_is_repeating = true
			_start_game()
			_talk(your_turn)
	elif _is_repeating and _game.board.turn == lesson.opening.side:
		_state = State.CHOOSING
		_status.text = "YOUR TURN"
	else:
		_state = State.WAITING
		_status.text = "WATCH"
		_ticks = WAITING_TICKS
		set_physics_process(true)


func _play_next_move() -> void:
	var move := _moves[_index]
	_state = State.SLIDING
	_input.last_move = [move.from, move.to]
	_input.pick(ChessBoard.NO_SQUARE)
	_view.slide(move)


func _on_slid() -> void:
	_game.play(_moves[_index])
	_view.board = _game.board
	_index += 1
	if _is_repeating:
		_next_turn()
		return
	var comment := Dialogue.new()
	comment.pages = [lesson.comments[_index - 1]]
	_talk(comment)


func _on_move_chosen(move: ChessMove) -> void:
	var right_move := _moves[_index]
	if move.equals(right_move):
		_play_next_move()
		return
	_view.cursor = right_move.from
	_input.pick(right_move.from)
	_talk(wrong_move)


func _ask_to_stop() -> void:
	if _state == State.TALKING:
		if _dialogue.choices:
			return
		_interrupted = _dialogue
	_talk(stop)


func _talk(dialogue: Dialogue, more_pages: Array[String] = []) -> void:
	_state = State.TALKING
	_dialogue = dialogue.filled({"opening": lesson.opening.title})
	_dialogue.pages.append_array(more_pages)
	_box.open(_dialogue)


func _on_chosen(choice: DialogueChoice) -> void:
	if choice == stop.choices[-1]:
		_is_over = true


func _on_dialogue_finished() -> void:
	if _is_over:
		finished.emit()
	elif _interrupted:
		_dialogue = _interrupted
		_interrupted = null
		_box.open(_dialogue)
	else:
		_next_turn()
