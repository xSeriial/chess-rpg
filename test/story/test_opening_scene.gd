extends GutTest
## The first minutes of a new game, played with real button presses.

const WIPE := BattleWipe.STEPS * BattleWipe.TICKS_PER_STEP
const FRIEND: ChessOpponent = preload("res://src/chess/opponents/friend.tres")
const PIP: NpcData = preload("res://src/overworld/npcs/pip.tres")
const INTRO: Dialogue = preload("res://src/story/pip/intro.tres")
const PLAY: DialogueChoice = preload("res://src/story/pip/play_choice.tres")
const HOUSE := "res://src/overworld/maps/friend_house.tscn"
const TOWN := "res://src/overworld/maps/home_town.tscn"

var _overworld: Overworld


func before_each() -> void:
	_overworld = load("res://src/overworld/overworld.tscn").instantiate()
	add_child_autofree(_overworld)


func after_each() -> void:
	for action in Player.DIRECTIONS:
		Input.action_release(action)


func test_a_new_game_starts_with_the_friend_talking() -> void:
	assert_true(_box().visible)
	assert_true(_player().is_busy)
	_press(&"button_a")
	assert_eq(_text(), TextPager.paginate(INTRO.pages)[0])
	var pip: Npc = _map().get_node("Pip")
	assert_eq(pip.data, PIP)
	assert_eq(_player().position + Vector2(0, 16), pip.position, "face to face")


func test_the_friend_explains_the_pieces_when_asked() -> void:
	_talk_until_the_choice()
	_press(&"pad_down")
	_press(&"button_a")
	var rules := INTRO.choices[1].next
	_press(&"button_a")
	assert_eq(_text(), TextPager.paginate(rules.pages)[0])
	var text := " ".join(rules.pages)
	for piece: String in ["rook", "bishop", "queen", "king", "knight", "pawn"]:
		assert_string_contains(text, piece)
	_talk_until_the_choice()
	_press(&"button_a")
	assert_false(_box().visible)
	simulate(_overworld.get_node("BattleWipe"), WIPE, 0.0, true)
	assert_not_null(_battle(), "the game starts after the rules")


func test_the_player_can_play_later() -> void:
	_talk_until_the_choice()
	for i in 2:
		_press(&"pad_down")
	_press(&"button_a")
	assert_false(_box().visible)
	assert_false(_player().is_busy)
	_press(&"button_a")
	_assert_says(PIP.dialogue)
	assert_has(PIP.dialogue.choices, PLAY)


func test_a_win_impresses_the_friend_for_good() -> void:
	_play_and_finish(true)
	_assert_says(PLAY.won)
	var pip: Npc = _map().get_node("Pip")
	assert_true(pip.visible, "says goodbye")
	_read_text()
	assert_true(_player().is_busy, "Pip walks to the door")
	for i in 200:
		simulate(pip, 1, 0.0)
		assert_eq(pip.position, pip.position.round())
		if i == 20:
			assert_true(pip.visible)
	assert_false(pip.visible)
	assert_eq(pip.cell(), (_map().get_node("Exit") as Door).cell())
	assert_false(_player().is_busy)

	_change_map(&"Exit")
	assert_eq(_map().scene_file_path, TOWN)
	_change_map(&"FriendHouseDoor")
	assert_eq(_map().scene_file_path, HOUSE)
	pip = _map().get_node("Pip")
	_player().enter(pip.cell() + Vector2i.DOWN, _map().is_blocked, Vector2i.UP)
	_press(&"button_a")
	_assert_says(PIP.later_dialogue)
	_close_text_without_a_game()

	# The map is loaded again on the way back.
	_change_map(&"Exit")
	_change_map(&"PlayerHouseDoor")
	assert_false(_box().visible, "the scene does not start again")
	assert_false((_map().get_node("Pip") as Npc).visible)


func test_the_house_of_the_friend_is_closed_before_the_first_win() -> void:
	var town: OverworldMap = load(TOWN).instantiate()
	add_child_autofree(town)
	assert_true((town.get_node("FriendHouseDoor") as Door).is_locked(town.progress))
	town.progress.complete(&"beat_pip")
	assert_false((town.get_node("FriendHouseDoor") as Door).is_locked(town.progress))


func test_the_friend_plays_better_at_home_after_the_journey() -> void:
	var progress := StoryProgress.new()
	var house: OverworldMap = load(HOUSE).instantiate()
	house.progress = progress
	add_child_autofree(house)
	var pip: Npc = house.get_node("Pip")
	progress.complete(&"beat_pip")
	var before := pip.interact(Vector2i.UP, progress, house.inventory).choices[0].opponent
	progress.complete(&"beat_pip_route_3")
	var after := pip.interact(Vector2i.UP, progress, house.inventory).choices[0].opponent
	assert_eq(before, FRIEND)
	assert_gt(after.depth, before.depth)


func test_without_a_win_the_friend_offers_another_game() -> void:
	_play_and_finish(false)
	_assert_says(PLAY.not_won)
	_close_text()
	_press(&"button_a")
	_assert_says(PIP.dialogue)


func test_the_friend_is_worse_than_a_beginner() -> void:
	var beginner: ChessOpponent = load("res://src/chess/opponents/beginner.tres")
	assert_eq(FRIEND.depth, 1)
	assert_gt(FRIEND.mistake_chance, beginner.mistake_chance)
	assert_gt(FRIEND.carelessness, beginner.carelessness)
	assert_eq(FRIEND.mistake_chance_in(FRIEND.min_thinking_msec), 100, "never sees the answer")
	assert_eq(FRIEND.pick_side(RandomNumberGenerator.new()), ChessPiece.Side.BLACK)


func test_the_friend_overlooks_a_free_queen() -> void:
	var game := ChessGame.new(ChessBoard.from_fen("4k3/pp6/8/4p3/3Q4/8/PP6/4K3 b - - 0 1"))
	var captures := 0
	for i in 40:
		var engine := ChessEngine.new()
		engine.random.seed = i
		if engine.find_move(game, FRIEND, FRIEND.min_thinking_msec).to_uci() == "e5d4":
			captures += 1
	assert_between(captures, 0, 20)


func test_every_choice_fits_into_the_list() -> void:
	for choice in INTRO.choices:
		assert_between(choice.label.length(), 1, 27)


func _play_and_finish(player_won: bool) -> void:
	_talk_until_the_choice()
	_press(&"button_a")
	simulate(_overworld.get_node("BattleWipe"), WIPE * 2, 0.0, true)
	assert_eq(_battle().opponent, FRIEND)
	_battle().finished.emit(player_won)
	assert_false(_box().visible)
	simulate(_overworld.get_node("Fade"), Fade.STEPS * 2, 0.0, true)
	assert_true(_map().can_process())


func _change_map(door: StringName) -> void:
	_map().door_entered.emit(_map().get_node(NodePath(door)))
	simulate(_overworld.get_node("Fade"), Fade.STEPS * 2, 0.0, true)


func _talk_until_the_choice() -> void:
	var choices: Control = _box().get_node("Choices")
	for i in 60:
		if not choices.visible:
			_press(&"button_a")
	assert_true(choices.visible)


## Picks the last choice.
func _close_text_without_a_game() -> void:
	_talk_until_the_choice()
	for i in 2:
		_press(&"pad_down")
	_press(&"button_a")
	assert_false(_box().visible)


func _read_text() -> void:
	for i in 60:
		if _box().visible:
			_press(&"button_a")
	assert_false(_box().visible)


func _close_text() -> void:
	_read_text()
	assert_false(_player().is_busy)


## Leaves the first page complete on the screen.
func _assert_says(dialogue: Dialogue) -> void:
	assert_true(_box().visible)
	assert_eq(_text(), TextPager.paginate(dialogue.pages)[0])


func _text() -> String:
	return (_box().get_node("Frame/Text") as Label).text


func _map() -> OverworldMap:
	for child in _overworld.get_children():
		if child is OverworldMap:
			return child
	return null


func _battle() -> ChessBattle:
	for child in _overworld.get_children():
		if child is ChessBattle:
			return child
	return null


func _player() -> Player:
	return _map().get_node("Player")


func _box() -> DialogueBox:
	return _map().get_node("DialogueBox")


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
