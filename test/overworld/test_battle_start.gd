extends GutTest
## Starting a chess battle on the map and coming back, played with real button presses.

const NPC_FRONT := Vector2i(17, 15)
const WIPE := BattleWipe.STEPS * BattleWipe.TICKS_PER_STEP
const BEGINNER: ChessOpponent = preload("res://src/chess/opponents/beginner.tres")
const PUZZLE: LessonPlan = preload("res://src/chess/puzzles/classroom.tres")

var _overworld: Overworld
var _map: OverworldMap
var _player: Player
var _wipe: BattleWipe


func before_each() -> void:
	_overworld = load("res://src/overworld/overworld.tscn").instantiate()
	_overworld.first_map = "res://src/overworld/maps/test_map.tscn"
	add_child_autofree(_overworld)
	_map = _overworld.get_node("TestMap")
	_player = _map.get_node("Player")
	_player.enter(NPC_FRONT, _map.is_blocked, Vector2i.UP)
	_wipe = _overworld.get_node("BattleWipe")


func test_no_battle_when_the_player_says_no() -> void:
	_talk_until_the_choice()
	_press(&"pad_down")
	_press(&"button_a")
	simulate(_wipe, WIPE, 0.0, true)
	assert_null(_battle())
	assert_true(_map.can_process())


func test_the_battle_appears_when_the_screen_is_covered() -> void:
	_talk_until_the_choice()
	_press(&"button_a")
	assert_false(_map.can_process())
	simulate(_wipe, WIPE - 1, 0.0, true)
	assert_null(_battle())
	simulate(_wipe, 1, 0.0, true)
	assert_not_null(_battle())
	assert_eq(_battle().opponent, BEGINNER)
	assert_false(_battle().can_process(), "still covered")
	simulate(_wipe, WIPE, 0.0, true)
	assert_true(_battle().can_process())
	assert_false(_map.can_process())


func test_the_player_is_back_at_the_same_place() -> void:
	var start := _player.position
	_talk_until_the_choice()
	_press(&"button_a")
	simulate(_wipe, WIPE * 2, 0.0, true)
	_battle().finished.emit(false)
	var fade: Fade = _overworld.get_node("Fade")
	simulate(fade, Fade.STEPS, 0.0, true)
	assert_true(_battle().is_queued_for_deletion())
	assert_false(_map.can_process())
	simulate(fade, Fade.STEPS, 0.0, true)
	assert_true(_map.can_process())
	assert_false(_player.is_busy)
	assert_eq(_player.position, start)


func test_games_and_lessons_show_the_cosmetics() -> void:
	var ocean: Cosmetic = Item.find(&"board_ocean")
	_map.inventory.toggle(ocean)
	var game := DialogueChoice.new()
	game.opponent = BEGINNER
	var lesson := DialogueChoice.new()
	lesson.lesson = PUZZLE
	for choice: DialogueChoice in [game, lesson]:
		if choice.opponent:
			_map.battle_requested.emit(choice)
		else:
			_map.lesson_requested.emit(choice)
		simulate(_wipe, WIPE * 2, 0.0, true)
		var view: BoardView = _overworld.get_child(-1).get_node("Board")
		assert_eq(view.squares, ocean.picture)
		_overworld.get_child(-1).finished.emit(false)
		simulate(_overworld.get_node("Fade"), Fade.STEPS * 2, 0.0, true)


func test_a_lucky_coin_counts_for_the_win() -> void:
	var game := DialogueChoice.new()
	game.opponent = BEGINNER
	game.reward = Reward.new()
	game.reward.min_money = 5
	game.reward.max_money = 5
	_map.battle_requested.emit(game)
	simulate(_wipe, WIPE * 2, 0.0, true)
	_battle().money_factor = 2
	_battle().finished.emit(true)
	simulate(_overworld.get_node("Fade"), Fade.STEPS * 2, 0.0, true)
	assert_eq(_map.inventory.money, 10)


func test_a_lesson_covers_the_map_until_it_is_over() -> void:
	var choice := DialogueChoice.new()
	choice.lesson = load("res://src/chess/lessons/italian_game.tres")
	var box: DialogueBox = _map.get_node("DialogueBox")
	box.chosen.emit(choice)
	box.finished.emit()
	assert_false(_map.can_process())
	simulate(_wipe, WIPE * 2, 0.0, true)
	var lesson := _overworld.get_child(-1) as ChessLesson
	assert_not_null(lesson)
	assert_eq(lesson.lesson, choice.lesson)
	assert_true(lesson.can_process())
	lesson.finished.emit(false)
	simulate(_overworld.get_node("Fade"), Fade.STEPS * 2, 0.0, true)
	assert_true(lesson.is_queued_for_deletion())
	assert_true(_map.can_process())
	assert_false(_player.is_busy)


func test_only_a_solved_puzzle_is_remembered() -> void:
	var choice := DialogueChoice.new()
	choice.lesson = PUZZLE
	choice.win_step = &"solved"
	choice.reward = Reward.new()
	choice.reward.min_money = 5
	choice.reward.max_money = 5
	for is_complete: bool in [false, true]:
		_map.lesson_requested.emit(choice)
		simulate(_wipe, WIPE * 2, 0.0, true)
		var puzzle := _overworld.get_child(-1) as ChessLesson
		assert_true(puzzle.is_puzzle)
		puzzle.finished.emit(is_complete)
		simulate(_overworld.get_node("Fade"), Fade.STEPS * 2, 0.0, true)
		assert_eq(_map.progress.is_complete(&"solved"), is_complete)
		assert_eq(_map.inventory.money, 5 if is_complete else 0)
		var box: DialogueBox = _map.get_node("DialogueBox")
		assert_eq(box.visible, is_complete)


func test_a_battle_waits_for_the_rest_of_the_dialogue() -> void:
	var box: DialogueBox = _map.get_node("DialogueBox")
	watch_signals(_map)
	var yes := DialogueChoice.new()
	yes.opponent = ChessOpponent.new()
	yes.next = Dialogue.new()
	yes.next.pages = ["Good luck!"]
	box.chosen.emit(yes)
	assert_signal_not_emitted(_map, "battle_requested")
	box.finished.emit()
	box.finished.emit()
	assert_signal_emit_count(_map, "battle_requested", 1)
	assert_signal_emitted_with_parameters(_map, "battle_requested", [yes])


func test_wipe_covers_dark_squares_first() -> void:
	simulate(_wipe, 1, 0.0, true)
	assert_false(_wipe.is_covered(Vector2i(1, 0)))
	_wipe.cover()
	simulate(_wipe, WIPE / 2, 0.0, true)
	assert_true(_wipe.is_covered(Vector2i(0, 9)))
	assert_false(_wipe.is_covered(Vector2i(0, 0)))
	simulate(_wipe, WIPE / 2, 0.0, true)
	for x in BattleWipe.COLUMNS:
		for y in BattleWipe.ROWS:
			assert_true(_wipe.is_covered(Vector2i(x, y)))


func _talk_until_the_choice() -> void:
	var choices: Control = _map.get_node("DialogueBox/Choices")
	_press(&"button_a")
	while not choices.visible:
		_press(&"button_a")


func _battle() -> ChessBattle:
	for child in _overworld.get_children():
		if child is ChessBattle:
			return child
	return null


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
