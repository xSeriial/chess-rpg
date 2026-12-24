extends MapTest
## The gate, the route and its trainers, played with real button presses.

const TOWN := "res://src/overworld/maps/home_town.tscn"
const ROUTE := "res://src/overworld/maps/route_1.tscn"
const GATE_FRONT := Vector2i(29, 14)
## On the path, where Tilda sees the player.
const IN_SIGHT := Vector2i(15, 11)

var _player: Player
var _box: DialogueBox


func after_each() -> void:
	for action in Player.DIRECTIONS:
		Input.action_release(action)


func test_the_gate_needs_the_letter() -> void:
	_load(TOWN)
	var gate: Gate = map.get_node("Gate")
	_player.enter(GATE_FRONT, map.is_blocked, Vector2i.RIGHT)
	_press(&"button_a")
	assert_eq(_box._dialogue, gate.closed)
	_close_text()
	assert_true(map.is_blocked(gate.cell()))
	var route_door: Door = map.get_node("RouteDoor")
	assert_does_not_have(reachable_cells(GATE_FRONT), route_door.cell())

	map.inventory.add(&"scout_letter")
	_press(&"button_a")
	assert_eq(_box._dialogue, gate.opened)
	_close_text()
	assert_eq(map.inventory.count(&"scout_letter"), 1, "the letter is kept")
	assert_false(gate.visible)
	assert_has(reachable_cells(GATE_FRONT), route_door.cell())
	assert_void_is_out_of_view(reachable_cells(GATE_FRONT))


func test_an_open_gate_stays_open() -> void:
	map = load(TOWN).instantiate()
	map.progress.complete(&"opened_town_gate")
	add_child_autofree(map)
	assert_false((map.get_node("Gate") as Gate).visible)


func test_the_route_and_the_town_are_connected() -> void:
	_load(ROUTE)
	var start := _player.cell()
	var reached := reachable_cells(start)
	assert_void_is_out_of_view(reached)
	assert_everyone_can_be_talked_to(start)
	var back: Door = map.get_node("TownDoor")
	assert_has(reached, back.cell())
	map.leave_door(&"TownDoor")
	assert_false(map.is_blocked(_player.cell()))
	assert_eq(back.target_map, TOWN)
	load_map(TOWN)
	var door: Door = map.get_node(NodePath(back.target_door))
	assert_eq(door.target_map, ROUTE)
	assert_eq(door.target_door, &"TownDoor")


func test_a_trainer_sees_the_player_and_starts_a_game() -> void:
	_load(ROUTE)
	watch_signals(map)
	var tilda: Trainer = map.get_node("Tilda")
	var exclamation: Sprite2D = tilda.get_node("Exclamation")
	_walk_into_sight()
	assert_eq(_player.cell(), IN_SIGHT)
	assert_true(exclamation.visible)
	assert_true(_player.is_busy)
	assert_false(_box.visible)
	Input.action_press(&"pad_right")
	for i in Trainer.SURPRISED_TICKS + 60:
		simulate(tilda, 1, 0.0)
		assert_eq(tilda.position, tilda.position.round())
		simulate(_player, 1, 0.0)
	Input.action_release(&"pad_right")
	assert_eq(_player.cell(), IN_SIGHT, "the player waits")
	assert_false(exclamation.visible)
	assert_eq(tilda.cell(), IN_SIGHT + Vector2i.UP)
	assert_eq(_player.facing(), Vector2i.UP, "face to face")
	assert_eq(_box._dialogue, tilda.data.dialogue)
	assert_signal_not_emitted(map, "battle_requested")
	_close_text()
	assert_signal_emitted_with_parameters(map, "battle_requested", [tilda.challenge()])


func test_a_beaten_trainer_never_plays_again() -> void:
	_load(ROUTE)
	var tilda: Trainer = map.get_node("Tilda")
	map.finish_battle(tilda.challenge(), true)
	assert_gt(map.inventory.money, 0)
	_close_text()
	_walk_into_sight()
	assert_false(_player.is_busy)
	watch_signals(map)
	_talk_to(tilda)
	assert_eq(_box._dialogue, tilda.data.later_dialogue)
	_close_text()
	assert_signal_not_emitted(map, "battle_requested")


func test_after_a_loss_the_player_can_go_on_or_ask_for_another_game() -> void:
	_load(ROUTE)
	var tilda: Trainer = map.get_node("Tilda")
	_talk_to(tilda)
	_close_text()
	map.finish_battle(tilda.challenge(), false)
	assert_eq(_box._dialogue, tilda.challenge().not_won)
	_close_text()
	_walk_into_sight()
	assert_false(_player.is_busy, "no challenge right after the game")
	watch_signals(map)
	_talk_to(tilda)
	_close_text()
	assert_signal_emitted_with_parameters(map, "battle_requested", [tilda.challenge()])


func test_a_trainer_only_looks_ahead_and_not_through_things() -> void:
	_load(ROUTE)
	var tilda: Trainer = map.get_node("Tilda")
	var free := func(_cell: Vector2i) -> bool: return false
	for distance in range(1, 7):
		var target := tilda.cell() + Vector2i.DOWN * distance
		assert_eq(tilda.sees(target, map.progress, free), distance <= tilda.sight, str(distance))
	for side: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i(1, 2)]:
		assert_false(tilda.sees(tilda.cell() + side, map.progress, free))
	var tree := tilda.cell() + Vector2i.DOWN
	var has_tree := func(cell: Vector2i) -> bool: return cell == tree
	assert_false(tilda.sees(tree + Vector2i.DOWN, map.progress, has_tree))


func test_every_trainer_watches_a_free_line_and_gets_stronger() -> void:
	_load(ROUTE)
	var last: ChessOpponent = load("res://src/chess/opponents/vera.tres")
	for trainer_name: String in ["Tilda", "Bruno", "Juna"]:
		var trainer: Trainer = map.get_node(trainer_name)
		var data: TrainerData = trainer.data
		assert_eq(data.later_step, data.challenge.win_step, trainer_name)
		assert_true(data.dialogue.choices.is_empty(), trainer_name)
		var end := trainer.cell() + Player.SHEET_ROWS[trainer.start_facing] * trainer.sight
		assert_true(trainer.sees(end, map.progress, map.is_blocked), trainer_name)
		var opponent := trainer.challenge().opponent
		assert_gte(opponent.depth, last.depth, trainer_name)
		assert_lt(opponent.mistake_chance, last.mistake_chance, trainer_name)
		assert_lt(opponent.carelessness, last.carelessness, trainer_name)
		assert_gt(opponent.weaknesses.size(), 0, trainer_name)
		last = opponent


func test_the_friend_challenges_the_player_and_walks_on_after_a_loss() -> void:
	_load(ROUTE)
	var pip: Trainer = map.get_node("PipRoute1")
	watch_signals(map)
	_player.enter(Vector2i(43, 14), map.is_blocked, Vector2i.RIGHT)
	Input.action_press(&"pad_right")
	simulate(_player, 16, 0.0)
	Input.action_release(&"pad_right")
	simulate(pip, Trainer.SURPRISED_TICKS + 60, 0.0)
	_close_text()
	assert_signal_emitted_with_parameters(map, "battle_requested", [pip.challenge()])
	map.finish_battle(pip.challenge(), false)
	_close_text()
	assert_true(pip.visible, "waits for another game")
	assert_false(_player.is_busy)
	map.finish_battle(pip.challenge(), true)
	_close_text()
	assert_true(_player.is_busy)
	var door: Door = map.get_node("CityDoor")
	for i in 100:
		simulate(pip, 1, 0.0)
		if pip.visible:
			assert_ne(pip.cell(), _player.cell(), "around the player")
	assert_false(pip.visible)
	assert_eq(pip.cell(), door.cell())
	assert_false(_player.is_busy)

	var progress := map.progress
	map = load(ROUTE).instantiate()
	map.progress = progress
	add_child_autofree(map)
	assert_false((map.get_node("PipRoute1") as Trainer).visible, "gone for good")


func test_a_friend_who_cannot_reach_the_door_leaves_anyway() -> void:
	_load(ROUTE)
	var pip: Trainer = map.get_node("PipRoute1")
	_player.enter(Vector2i(45, 14), map.is_blocked, Vector2i.LEFT)
	map.finish_battle(pip.challenge(), true)
	_close_text()
	simulate(pip, 2, 0.0)
	assert_false(pip.visible)
	assert_false(_player.is_busy)


func test_start_during_the_last_step_opens_no_menu_in_a_challenge() -> void:
	_load(ROUTE)
	watch_signals(map)
	_player.enter(IN_SIGHT + Vector2i.LEFT, map.is_blocked, Vector2i.RIGHT)
	Input.action_press(&"pad_right")
	simulate(_player, 8, 0.0)
	_press(&"button_start")
	simulate(_player, 20, 0.0)
	assert_true(_player.is_busy)
	assert_signal_not_emitted(map, "menu_requested")


func _load(path: String) -> void:
	load_map(path)
	_player = map.get_node("Player")
	_box = map.get_node("DialogueBox")


func _walk_into_sight() -> void:
	_player.enter(IN_SIGHT + Vector2i.LEFT, map.is_blocked, Vector2i.RIGHT)
	Input.action_press(&"pad_right")
	simulate(_player, 16, 0.0)
	Input.action_release(&"pad_right")


func _talk_to(npc: Npc) -> void:
	_player.enter(npc.cell() + Vector2i.LEFT, map.is_blocked, Vector2i.RIGHT)
	_press(&"button_a")
	assert_true(_box.visible)


func _close_text() -> void:
	for i in 20:
		if _box.visible:
			_press(&"button_a")
	assert_false(_box.visible)


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
