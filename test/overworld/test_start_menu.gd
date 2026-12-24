extends GutTest
## The start menu in the overworld, played with real button presses.

const NPC_FRONT := Vector2i(17, 15)
const HOUSE_FRONT := Vector2i(11, 14)

var _overworld: Overworld
var _map: OverworldMap
var _player: Player
var _menu: StartMenu


func before_each() -> void:
	_overworld = load("res://src/overworld/overworld.tscn").instantiate()
	_overworld.first_map = "res://src/overworld/maps/test_map.tscn"
	add_child_autofree(_overworld)
	_menu = _overworld.get_node("StartMenu")
	_map = _overworld.get_node("TestMap")
	_player = _map.get_node("Player")


func after_each() -> void:
	for action in Player.DIRECTIONS:
		Input.action_release(action)


func test_start_opens_the_menu_in_the_top_right_corner() -> void:
	assert_false(_menu.visible)
	_open()
	assert_true(_menu.visible)
	assert_eq((_menu.get_node("List") as Control).get_rect(), Rect2(160, 0, 80, 80))
	assert_eq((_menu.get_node("List/Labels") as Label).text, "BAG\nSAVE\nBUTTONS\nEXIT")


func test_b_start_and_a_on_exit_close_the_menu() -> void:
	for action: StringName in [&"button_b", &"button_start", &"button_a"]:
		_open()
		assert_true(_menu.visible, action)
		for i in 3:
			_press(&"pad_down")
		_press(action)
		simulate(_player, 2, 0.0)
		assert_false(_menu.visible, action)
		assert_true(_player.can_process(), action)


func test_the_world_stands_still_while_the_menu_is_open() -> void:
	_open()
	assert_false(_map.can_process())
	assert_false(_player.can_process())


func test_the_closing_press_does_not_talk_to_an_npc() -> void:
	_player.enter(NPC_FRONT, _map.is_blocked, Vector2i.UP)
	_open()
	for i in 3:
		_press(&"pad_down")
	_press(&"button_a")
	assert_false(_box().visible)
	_press(&"button_a")
	assert_true(_box().visible, "the next press does")


func test_does_not_open_during_a_dialogue() -> void:
	_player.enter(NPC_FRONT, _map.is_blocked, Vector2i.UP)
	_press(&"button_a")
	assert_true(_box().visible)
	_open()
	assert_false(_menu.visible)


func test_a_press_during_a_step_opens_it_after_the_step() -> void:
	var start := _player.position
	Input.action_press(&"pad_down")
	simulate(_player, 8, 0.0)
	_press(&"button_start")
	simulate(_player, 8, 0.0)
	assert_false(_menu.visible)
	simulate(_player, 1, 0.0)
	assert_true(_menu.visible)
	assert_eq(_player.position, start + Vector2(0, 16))


func test_does_not_open_during_a_map_change() -> void:
	_player.enter(HOUSE_FRONT, _map.is_blocked, Vector2i.UP)
	Input.action_press(&"pad_up")
	simulate(_player, 8, 0.0)
	_press(&"button_start")
	simulate(_player, 8, 0.0)
	assert_false(_map.can_process(), "the fade has started")
	_press(&"button_start")
	var fade: Fade = _overworld.get_node("Fade")
	simulate(fade, Fade.STEPS * 2, 0.0)
	assert_false(_menu.visible)


func _box() -> DialogueBox:
	return _map.get_node("DialogueBox")


func _open() -> void:
	_press(&"button_start")
	simulate(_player, 1, 0.0)


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
