class_name ChessLesson
extends CanvasLayer
## A teacher plays an example move by move. Then the player repeats the moves of their side, and
## solves the exercises. A puzzle has no example, and nobody helps after a wrong move.

## The lesson is over or was stopped.
signal finished(is_complete: bool)

enum State { TALKING, WAITING, SLIDING, CHOOSING, PROMOTING }

## A short break before the teacher moves a piece.
const WAITING_TICKS := 20

@export var is_puzzle := false
## {topic} stands for the name of the opening or pattern in all texts.
@export var intro: Dialogue
@export var your_turn: Dialogue
@export var wrong_move: Dialogue
@export var solved: Dialogue
@export var exercise: Dialogue
@export var done: Dialogue
## The last choice stops the lesson.
@export var stop: Dialogue

## Must be set before the lesson enters the tree.
var lesson: LessonPlan
## Can be set before the lesson enters the tree. Its cosmetics are shown.
var inventory := Inventory.new()

var _state := State.TALKING
var _game: ChessGame
var _puzzle: ChessPuzzle
## Round 0 is the example, in round 1 the player repeats it, and then come the exercises.
var _round := 0
var _side: ChessPiece.Side
var _move: ChessMove
var _index := 0
var _is_praised := false
var _is_over := false
var _is_complete := false
var _ticks := 0
var _input: BoardInput
## The text in the box, and the one that comes back when the player does not stop the lesson.
var _dialogue: Dialogue
var _interrupted: Dialogue

@onready var _view: BoardView = $Board
@onready var _status: Label = $Status/Text
@onready var _promotions: ChoiceList = $Promotions
@onready var _box: DialogueBox = $DialogueBox


func _ready() -> void:
	set_physics_process(false)
	_view.slid.connect(_on_slid)
	_view.dress(inventory)
	_box.chosen.connect(_on_chosen)
	_box.finished.connect(_on_dialogue_finished)
	_start_round(1 if is_puzzle else 0)
	_talk(intro)


func _physics_process(_delta: float) -> void:
	_ticks -= 1
	if _ticks == 0:
		set_physics_process(false)
		_play(_puzzle.solution()[_index])


func _unhandled_input(event: InputEvent) -> void:
	if _state == State.PROMOTING:
		_choose_promotion(event)
	elif _is_over or _state not in [State.TALKING, State.CHOOSING]:
		return
	elif Input.is_action_just_pressed_by_event(&"button_start", event):
		_ask_to_stop()
	elif _state == State.CHOOSING:
		_input.handle(event)


func _start_round(number: int) -> void:
	_round = number
	_index = 0
	_is_praised = false
	_puzzle = lesson.example() if number < 2 else lesson.exercises[number - 2]
	_side = lesson.side() if number < 2 else _puzzle.side()
	_game = _puzzle.start()
	_view.board = _game.board
	_input = BoardInput.new(_view, _game, _side)
	_input.move_chosen.connect(_on_move_chosen)
	_input.pick(ChessBoard.NO_SQUARE)


## Goes on after a text or a move.
func _next_turn() -> void:
	if _index == _puzzle.solution().size():
		_end_round()
	elif _round > 0 and _game.board.turn == _side:
		_state = State.CHOOSING
		_status.text = tr("YOUR TURN")
	else:
		_state = State.WAITING
		_status.text = tr("WATCH")
		_ticks = WAITING_TICKS
		set_physics_process(true)


## The last position stays on the board until the player has read the text.
func _end_round() -> void:
	if _round == lesson.exercises.size() + 1:
		_is_over = true
		_is_complete = true
		var tips: Array[String] = []
		if lesson.tip:
			tips.append(lesson.tip)
		_talk(done, tips)
	elif _round > 0 and not _is_praised:
		_is_praised = true
		_talk(solved)
	else:
		_start_round(_round + 1)
		_talk(your_turn if _round == 1 else exercise)


func _play(move: ChessMove) -> void:
	_move = move
	_state = State.SLIDING
	_input.last_move = [move.from, move.to]
	_input.pick(ChessBoard.NO_SQUARE)
	_view.slide(move)


func _on_slid() -> void:
	_game.play(_move)
	_view.board = _game.board
	_index += 1
	if _round > 0:
		_next_turn()
		return
	var comment := Dialogue.new()
	comment.pages = [lesson.comments[_index - 1]]
	_talk(comment)


func _on_move_chosen(move: ChessMove) -> void:
	if _game.legal_moves.any(move.equals):
		_answer(move)
	else:
		# Only a promotion is not legal without a piece.
		_move = move
		_state = State.PROMOTING
		_promotions.open(ChessBattle.PROMOTION_LABELS)


func _choose_promotion(event: InputEvent) -> void:
	if Input.is_action_just_pressed_by_event(&"button_a", event):
		_promotions.hide()
		_move.promotion = ChessBoard.PROMOTIONS[_promotions.selected]
		_answer(_move)
	elif Input.is_action_just_pressed_by_event(&"button_b", event):
		_promotions.hide()
		_state = State.CHOOSING


## Plays the move if it is right.
func _answer(move: ChessMove) -> void:
	if _puzzle.is_right(_game, _index, move):
		_play(move)
		return
	if is_puzzle:
		_input.pick(ChessBoard.NO_SQUARE)
	else:
		var right_piece := _puzzle.solution()[_index].from
		_view.cursor = right_piece
		_input.pick(right_piece)
	_talk(wrong_move)


func _ask_to_stop() -> void:
	if _state == State.TALKING:
		if _dialogue.choices:
			return
		_interrupted = _dialogue
	_talk(stop)


func _talk(dialogue: Dialogue, more_pages: Array[String] = []) -> void:
	_state = State.TALKING
	_dialogue = dialogue.filled({"topic": lesson.topic()})
	_dialogue.pages.append_array(more_pages)
	_box.open(_dialogue)


func _on_chosen(choice: DialogueChoice) -> void:
	if choice == stop.choices[-1]:
		_is_over = true


func _on_dialogue_finished() -> void:
	if _is_over:
		finished.emit(_is_complete)
	elif _interrupted:
		_dialogue = _interrupted
		_interrupted = null
		_box.open(_dialogue)
	else:
		_next_turn()
