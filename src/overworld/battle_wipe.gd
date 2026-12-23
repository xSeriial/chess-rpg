class_name BattleWipe
extends CanvasLayer
## Covers the screen in the pattern of a chess board, first the dark squares, then the light ones.

signal finished

const SQUARE := 16
const COLUMNS := 15
const ROWS := 10
const STEPS := ROWS * 2
const TICKS_PER_STEP := 2

var _ticks := 0
var _target := 0

@onready var _squares: Node2D = $Squares


func _ready() -> void:
	set_physics_process(false)
	_squares.draw.connect(_draw_squares)


func cover() -> void:
	_start(STEPS)


func uncover() -> void:
	_start(0)


func is_covered(cell: Vector2i) -> bool:
	var is_light := (cell.x + cell.y) % 2 == 0
	return _ticks / TICKS_PER_STEP > cell.y + (ROWS if is_light else 0)


func _physics_process(_delta: float) -> void:
	_ticks += signi(_target - _ticks)
	_squares.queue_redraw()
	if _ticks == _target:
		set_physics_process(false)
		finished.emit()


func _start(step: int) -> void:
	_target = step * TICKS_PER_STEP
	set_physics_process(true)


func _draw_squares() -> void:
	for x in COLUMNS:
		for y in ROWS:
			if is_covered(Vector2i(x, y)):
				_squares.draw_rect(Rect2(x * SQUARE, y * SQUARE, SQUARE, SQUARE), Color.BLACK)
