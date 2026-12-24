extends GutTest
## A whole school day, played with real button presses: class, club, match and bed.

const MAPS := "res://src/overworld/maps/"
const STUDENTS: Array[String] = ["Marlo", "Ivy", "Otto"]
const BED_SIDE := Vector2i(8, 2)

var _overworld: Overworld


func before_each() -> void:
	_overworld = load("res://src/overworld/overworld.tscn").instantiate()
	_overworld.first_map = MAPS + "chess_club.tscn"
	add_child_autofree(_overworld)


func test_the_club_opens_after_the_class() -> void:
	_go_to(&"Exit", "classroom")
	var door: Door = _map().get_node("ClubDoor")
	assert_true(_map().is_blocked(door.cell()))
	assert_not_null(door.locked_dialogue)
	_map().progress.complete(StoryProgress.CLASS_STEP)
	assert_false(_map().is_blocked(door.cell()))


func test_every_student_plays_and_can_be_reached() -> void:
	var opponents: Array[ChessOpponent] = []
	for student in STUDENTS:
		var npc: Npc = _map().get_node(student)
		_stand_at(npc.cell() + Vector2i.DOWN)
		var data := npc.data
		assert_not_null(data.later_dialogue)
		assert_eq(data.later_step, StoryProgress.MATCH_STEP)
		var choice := data.dialogue.choices[0]
		assert_eq(choice.played_step, StoryProgress.MATCH_STEP)
		assert_not_null(choice.won)
		assert_not_null(choice.not_won)
		assert_does_not_have(opponents, choice.opponent)
		opponents.append(choice.opponent)
	# From Marlo to Otto they get better.
	for i in 2:
		assert_gt(opponents[i].mistake_chance, opponents[i + 1].mistake_chance)
		assert_gt(opponents[i].carelessness, opponents[i + 1].carelessness)


func test_there_is_one_match_per_day_whatever_the_result() -> void:
	for player_won: bool in [true, false]:
		_play_against("Ivy", player_won)
		assert_true(_map().progress.is_complete(StoryProgress.MATCH_STEP))
		for student in STUDENTS:
			assert_false(_talk_to(student), student + " does not play again")
		_map().progress.start_next_day()


func test_a_player_who_says_no_can_still_play() -> void:
	assert_true(_talk_to("Marlo"))
	_press(&"pad_down")
	_press(&"button_a")
	assert_false(_map().progress.is_complete(StoryProgress.MATCH_STEP))
	assert_true(_talk_to("Marlo"))


func test_the_bed_only_works_after_the_match() -> void:
	_go_to(&"Exit", "classroom")
	_go_to(&"Exit", "home_town")
	_go_to(&"PlayerHouseDoor", "player_room")
	_stand_at(BED_SIDE)
	assert_false(_talk())
	_map().progress.complete(StoryProgress.MATCH_STEP)
	assert_true(_talk())
	_press(&"pad_down")
	_press(&"button_a")
	assert_true(_map().can_process(), "stays up")
	assert_eq(_map().progress.day, 1)


func test_sleeping_starts_the_next_day() -> void:
	_go_to(&"Exit", "classroom")
	_go_to(&"Exit", "home_town")
	_go_to(&"PlayerHouseDoor", "player_room")
	var progress := _map().progress
	progress.complete(StoryProgress.CLASS_STEP)
	progress.complete(StoryProgress.MATCH_STEP)
	_stand_at(BED_SIDE)
	assert_true(_talk())
	_press(&"button_a")
	assert_false(_map().can_process())
	simulate(_fade(), Fade.STEPS - 1, 0.0, true)
	assert_eq(progress.day, 1, "not before the screen is black")
	simulate(_fade(), 1, 0.0, true)
	assert_eq(progress.day, 2)
	simulate(_fade(), Fade.STEPS, 0.0, true)
	assert_true(_map().can_process())
	var morning := _map().morning.pages[0]
	assert_string_contains(morning, "{day}")
	assert_eq(_text(), morning.replace("{day}", "2"))
	_close_text()
	assert_false(progress.is_complete(StoryProgress.CLASS_STEP))
	assert_false(_talk(), "not tired in the morning")


func _play_against(student: String, player_won: bool) -> void:
	assert_true(_talk_to(student), student)
	_press(&"button_a")
	var wipe: BattleWipe = _overworld.get_node("BattleWipe")
	simulate(wipe, BattleWipe.STEPS * BattleWipe.TICKS_PER_STEP * 2, 0.0, true)
	var battle := _battle()
	var choice := (_map().get_node(student) as Npc).data.dialogue.choices[0]
	assert_eq(battle.opponent, choice.opponent)
	battle.finished.emit(player_won)
	simulate(_fade(), Fade.STEPS * 2, 0.0, true)
	var reaction := choice.won if player_won else choice.not_won
	assert_eq(_text(), TextPager.paginate(reaction.pages)[0])
	_close_text()


func _go_to(door: StringName, map: String) -> void:
	_map().door_entered.emit(_map().get_node(NodePath(door)))
	simulate(_fade(), Fade.STEPS * 2, 0.0, true)
	assert_eq(_map().scene_file_path, MAPS + map + ".tscn")


func _talk_to(student: String) -> bool:
	_stand_at((_map().get_node(student) as Npc).cell() + Vector2i.DOWN)
	return _talk()


func _stand_at(cell: Vector2i) -> void:
	assert_false(_map().is_blocked(cell))
	(_map().get_node("Player") as Player).enter(cell, _map().is_blocked, Vector2i.UP)


## Reads the whole text. Returns true if it ends with a choice, and false if it is over.
func _talk() -> bool:
	_press(&"button_a")
	assert_true(_box().visible)
	for i in 20:
		if _choices().visible:
			return true
		if not _box().visible:
			return false
		_press(&"button_a")
	return false


func _close_text() -> void:
	for i in 30:
		if _box().visible:
			_press(&"button_a")
	assert_false((_map().get_node("Player") as Player).is_busy)


func _text() -> String:
	return (_box().get_node("Frame/Text") as Label).text


func _box() -> DialogueBox:
	return _map().get_node("DialogueBox")


func _choices() -> Control:
	return _box().get_node("Choices")


func _fade() -> Fade:
	return _overworld.get_node("Fade")


## The old battle is freed later, so it must not be found again.
func _battle() -> ChessBattle:
	for child in _overworld.get_children():
		if child is ChessBattle and not child.is_queued_for_deletion():
			return child
	return null


func _map() -> OverworldMap:
	for child in _overworld.get_children():
		if child is OverworldMap:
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
