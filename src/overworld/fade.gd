class_name Fade
extends CanvasLayer
## Covers the screen in black, in steps like the 16 brightness levels of the GBA.

signal finished

const STEPS := 16

var _step := 0
var _target := 0

@onready var _black: ColorRect = $Black


func _ready() -> void:
	set_physics_process(false)


func fade_out() -> void:
	_start(STEPS)


func fade_in() -> void:
	_start(0)


func _physics_process(_delta: float) -> void:
	_step += signi(_target - _step)
	_black.color.a = float(_step) / STEPS
	if _step == _target:
		set_physics_process(false)
		finished.emit()


func _start(target: int) -> void:
	_target = target
	set_physics_process(true)
