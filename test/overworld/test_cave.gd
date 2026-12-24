extends MapTest
## The side mission in the cave, played with real button presses.

const CAVE := "res://src/overworld/maps/cave.tscn"
const START := Vector2i(5, 17)
## Solves the stones from the start. Capitals walk, small letters push.
const SOLUTION := "UUUUULdDRDlLdDRDDRRRRUUUUlLlLDDLLLLDrRrURRdDLDrRrUULUULLd"
const KEYS: Dictionary[String, StringName] = {
	"U": &"pad_up", "D": &"pad_down", "L": &"pad_left", "R": &"pad_right"
}

var _player: Player
var _box: DialogueBox


func after_each() -> void:
	for action in Player.DIRECTIONS:
		Input.action_release(action)


func test_the_stones_open_the_first_gate() -> void:
	_load()
	var puzzle: StonePuzzle = map.get_node("StonePuzzle")
	_play(SOLUTION.left(-1))
	assert_false(map.progress.is_complete(puzzle.solved_step))
	assert_true(map.is_blocked(Vector2i(5, 11)))
	_play(SOLUTION.right(1))
	assert_eq(_box._dialogue, puzzle.solved)
	assert_true(map.progress.is_complete(puzzle.solved_step))
	assert_false(map.is_blocked(Vector2i(5, 11)))


func test_solved_stones_stay_and_others_return() -> void:
	_load()
	var first: Boulder = map.get_node("Boulder1")
	var start := first.cell()
	_play(SOLUTION.left(7))
	assert_eq(first.cell(), start + Vector2i.DOWN)
	_load()
	assert_eq((map.get_node("Boulder1") as Boulder).cell(), start)
	_load([&"solved_cave_stones"])
	assert_true((map.get_node("StonePuzzle") as StonePuzzle).is_solved())
	var boulder: Boulder = map.get_node("Boulder1")
	assert_false(_can_push(boulder), "a solved puzzle cannot be broken")


func test_stones_stop_at_things_and_never_close_the_way_out() -> void:
	_load()
	var boulder: Boulder = map.get_node("Boulder1")
	boulder.position = Vector2(START + Vector2i.UP) * GridWalker.TILE_SIZE
	_player.bumped.emit(boulder.cell(), Vector2i.DOWN)
	assert_false(_player.is_busy, "in front of the exit")
	boulder.position = Vector2(START) * GridWalker.TILE_SIZE
	_player.bumped.emit(boulder.cell(), Vector2i.DOWN)
	assert_false(_player.is_busy, "on the exit")
	boulder.position = Vector2(START + Vector2i(1, -5)) * GridWalker.TILE_SIZE
	_player.bumped.emit(boulder.cell(), Vector2i.UP)
	assert_false(_player.is_busy, "a wall")


func test_plates_lie_on_the_floor_below_everyone() -> void:
	_load()
	var ground: TileMapLayer = map.get_node("Ground")
	for plate in (map.get_node("StonePuzzle") as StonePuzzle)._plates():
		assert_gt(plate.z_index, ground.z_index)
		assert_lt(plate.z_index, _player.z_index)
		assert_lt(plate.z_index, (map.get_node("Boulder1") as Boulder).z_index)


func test_the_statue_opens_the_second_gate_only_for_two_right_answers() -> void:
	_load()
	for labels: Array in [["A RIVER"], ["A ROAD", "A HILL"]]:
		_ask_statue(labels)
		assert_false(map.progress.is_complete(&"solved_cave_riddles"), str(labels))
	_ask_statue(["A ROAD", "A HOLE"])
	assert_true(map.progress.is_complete(&"solved_cave_riddles"))
	assert_false(map.is_blocked(Vector2i(5, 7)))


func test_the_chess_puzzle_opens_the_last_gate() -> void:
	_load()
	var board: Sign = map.get_node("Puzzle")
	var yes := board.dialogue.choices[0]
	assert_true(yes.lesson is PuzzleChallenge)
	map.finish_lesson(yes, false)
	assert_true(map.is_blocked(Vector2i(5, 3)))
	map.finish_lesson(yes, true)
	assert_false(map.is_blocked(Vector2i(5, 3)))


func test_all_rooms_need_their_puzzle() -> void:
	var steps: Array[StringName] = []
	var gates := [Vector2i(5, 11), Vector2i(5, 7), Vector2i(5, 3)]
	var all: Array[StringName] = [
		&"solved_cave_stones", &"solved_cave_riddles", &"solved_cave_chess"
	]
	for i in 3:
		steps.append(all[i])
		_load(steps)
		var reached := reachable_cells(START)
		assert_has(reached, gates[i])
		if i < 2:
			assert_does_not_have(reached, gates[i + 1])


func test_the_dog_joins_the_player_and_follows() -> void:
	_load()
	assert_null(map._companion)
	var dog: LostDog = map.get_node("LostDog")
	_player.enter(dog.cell() + Vector2i.DOWN, map.is_blocked, Vector2i.UP)
	_press(&"button_a")
	assert_eq(_box._dialogue, dog.data.dialogue)
	assert_false(dog.visible)
	var companion := map._companion
	assert_eq(companion.cell(), dog.cell())
	assert_true(companion.visible)
	_close_text()
	_play("L")
	assert_eq(companion.cell(), dog.cell() + Vector2i.DOWN, "where the player was")
	_play("L")
	assert_eq(companion.cell(), _player.cell() + Vector2i.RIGHT)
	assert_eq(companion.position, Vector2(companion.cell() * GridWalker.TILE_SIZE))


func test_the_dog_is_always_one_tile_behind_on_whole_pixels() -> void:
	_load([Companion.RESCUED_STEP])
	var companion := map._companion
	assert_false(companion.visible, "until the player walks")
	_play("U")
	assert_true(companion.visible)
	Input.action_press(&"pad_up")
	for speed: StringName in [&"button_a", &"button_b"]:
		Input.action_press(speed)
		for i in 10:
			simulate(map, 1, 0.0)
			assert_eq(companion.position - _player.position, Vector2(0, 16))
		Input.action_release(speed)


func test_the_player_can_talk_to_the_dog_and_walk_through_it() -> void:
	_load([Companion.RESCUED_STEP])
	_play("UU")
	var companion := map._companion
	assert_false(map.is_blocked(companion.cell()))
	_player.turn(Vector2i.DOWN)
	_press(&"button_a")
	assert_eq(_box._dialogue, companion.dialogue)
	_close_text()
	var place := companion.cell()
	_play("D")
	assert_eq(_player.cell(), place)
	assert_eq(companion.cell(), place + Vector2i.UP)


func test_the_dog_is_on_every_map() -> void:
	for file in ResourceLoader.list_directory("res://src/overworld/maps/"):
		map = load("res://src/overworld/maps/" + file).instantiate()
		map.progress.complete(Companion.RESCUED_STEP)
		add_child_autofree(map)
		assert_not_null(map._companion, file)
		assert_eq(map._companion.cell(), map.player_cell(), file)


func _load(steps: Array[StringName] = []) -> void:
	map = load(CAVE).instantiate()
	for step in steps:
		map.progress.complete(step)
	add_child_autofree(map)
	_player = map.get_node("Player")
	_box = map.get_node("DialogueBox")
	map.leave_door(&"Exit")
	assert_eq(_player.cell(), START)


func _play(way: String) -> void:
	for key in way:
		var action := KEYS[key.to_upper()]
		var direction := Player.DIRECTIONS[action]
		var target := _player.cell() + direction
		var is_push := key != key.to_upper()
		_player.turn(direction)
		Input.action_press(action)
		simulate(map, 1, 0.0)
		Input.action_release(action)
		assert_eq(_player.is_busy, is_push)
		simulate(map, 17, 0.0)
		if not _box.visible:
			assert_eq(_player.is_busy, false)
		if is_push:
			target -= direction
		assert_eq(_player.cell(), target)


func _can_push(boulder: Boulder) -> bool:
	for direction in Player.SHEET_ROWS:
		_player.bumped.emit(boulder.cell(), direction)
		if _player.is_busy:
			return true
	return false


func _ask_statue(labels: Array) -> void:
	var statue: Sign = map.get_node("Statue")
	_player.enter(statue.cell() + Vector2i.DOWN, map.is_blocked, Vector2i.UP)
	_press(&"button_a")
	for label: String in labels:
		for i in 20:
			if _box._choices.visible:
				break
			_press(&"button_a")
		var choice: DialogueChoice = null
		for option in _box._dialogue.choices:
			if option.label == label:
				choice = option
		for i in _box._dialogue.choices.find(choice):
			_press(&"pad_down")
		_press(&"button_a")
	_close_text()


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
