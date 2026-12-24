extends GutTest

const ACTIONS: Array[StringName] = [&"pad_up", &"pad_down", &"pad_left", &"pad_right", &"button_b"]
const START := Vector2i(4, 4)
## Enough ticks for a turn and one step.
const TURN_AND_STEP := 1 + GridWalker.TURN_TICKS + 16

var _player: Player


func before_each() -> void:
	_player = load("res://src/overworld/player.tscn").instantiate()
	add_child_autofree(_player)
	_player.enter(START, func(_cell: Vector2i) -> bool: return false)


func after_each() -> void:
	for action in ACTIONS:
		Input.action_release(action)


func test_enters_on_the_given_cell() -> void:
	assert_eq(_player.position, Vector2(64, 64))


func test_walks_with_the_pad() -> void:
	var cases := {
		&"pad_up": Vector2i.UP,
		&"pad_left": Vector2i.LEFT,
		&"pad_right": Vector2i.RIGHT,
	}
	for action: StringName in cases:
		_player.enter(START, func(_cell: Vector2i) -> bool: return false)
		Input.action_press(action)
		simulate(_player, TURN_AND_STEP, 0.0)
		Input.action_release(action)
		assert_eq(_player.position, Vector2((START + cases[action]) * 16), action)


func test_clothes_follow_every_frame() -> void:
	var sprite: CharacterSprite = _player.get_node("Sprite")
	var clothes: CharacterSprite = _player.get_node("Clothes")
	_player.dress(Item.find(&"clothes_crown") as Cosmetic)
	assert_true(clothes.visible)
	var frames := {}
	for action: StringName in [&"pad_up", &"pad_left", &"pad_right", &"pad_down"]:
		Input.action_press(action)
		for i in 40:
			simulate(_player, 1, 0.0)
			assert_eq(clothes.frame_coords, sprite.frame_coords)
			frames[sprite.frame_coords] = true
		Input.action_release(action)
		simulate(_player, 100, 0.0)
		assert_eq(clothes.frame_coords, sprite.frame_coords)
	assert_gt(frames.size(), 8)
	_player.dress(null)
	assert_false(clothes.visible)


func test_runs_while_b_is_held() -> void:
	Input.action_press(&"button_b")
	Input.action_press(&"pad_down")
	simulate(_player, 8, 0.0)
	assert_eq(_player.position, Vector2(64, 80))


func test_enters_with_the_given_facing() -> void:
	_player.enter(START, func(_cell: Vector2i) -> bool: return false, Vector2i.LEFT)
	assert_eq((_player.get_node("Sprite") as Sprite2D).frame_coords, Vector2i(0, 2))


func test_tells_when_a_step_is_over() -> void:
	watch_signals(_player)
	Input.action_press(&"pad_down")
	simulate(_player, 15, 0.0)
	assert_signal_not_emitted(_player, "stepped")
	simulate(_player, 1, 0.0)
	assert_signal_emitted_with_parameters(_player, "stepped", [START + Vector2i.DOWN])
	Input.action_release(&"pad_down")
	simulate(_player, 16, 0.0)
	assert_signal_emit_count(_player, "stepped", 1)


func test_the_newest_direction_wins() -> void:
	Input.action_press(&"pad_down")
	simulate(_player, 16, 0.0)
	Input.action_press(&"pad_right")
	simulate(_player, 16, 0.0)
	assert_eq(_player.position, Vector2(80, 80), "walks right while down is still held")
	Input.action_release(&"pad_right")
	simulate(_player, 16, 0.0)
	assert_eq(_player.position, Vector2(80, 96), "walks down again")


func test_shows_the_frame_for_step_and_direction() -> void:
	var sprite: Sprite2D = _player.get_node("Sprite")
	assert_eq(sprite.frame_coords, Vector2i(0, 0))
	Input.action_press(&"pad_down")
	simulate(_player, 1, 0.0)
	assert_eq(sprite.frame_coords, Vector2i(1, 0))
	Input.action_release(&"pad_down")
	simulate(_player, 15, 0.0)
	var rows := {&"pad_down": 0, &"pad_up": 1, &"pad_left": 2, &"pad_right": 3}
	for action: StringName in rows:
		Input.action_press(action)
		simulate(_player, 1, 0.0)
		assert_eq(sprite.frame_coords.y, rows[action], action)
		Input.action_release(action)
		simulate(_player, 16, 0.0)


func test_plays_idle_frames_only_while_standing() -> void:
	var sprite: Sprite2D = _player.get_node("Sprite")
	simulate(_player, CharacterSprite.IDLE_FRAME_TICKS + 1, 0.0)
	assert_eq(sprite.frame_coords, Vector2i(3, 0), "first idle frame")
	Input.action_press(&"pad_down")
	for tick in 64:
		simulate(_player, 1, 0.0)
		assert_lt(sprite.frame_coords.x, 3, "walk frame in tick %d" % tick)
	Input.action_release(&"pad_down")
	simulate(_player, CharacterSprite.IDLE_FRAME_TICKS, 0.0)
	assert_eq(sprite.frame_coords.x, 0, "stands before the hair moves again")
	simulate(_player, 1, 0.0)
	assert_eq(sprite.frame_coords.x, 3)


func test_camera_keeps_the_player_in_the_centre() -> void:
	var camera: Camera2D = _player.get_node("Camera")
	assert_true(camera.is_current())
	assert_false(camera.position_smoothing_enabled)
	# The 16x32 sprite starts one tile above the player's cell.
	assert_eq(camera.global_position, _player.position + Vector2(8, 0))
