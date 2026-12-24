@abstract class_name SchoolTest
extends GutTest
## Helpers for tests that start in the chess club and are played with real button presses.

const MAPS := "res://src/overworld/maps/"

var _overworld: Overworld


func before_each() -> void:
	_overworld = load("res://src/overworld/overworld.tscn").instantiate()
	_overworld.first_map = MAPS + "chess_club.tscn"
	add_child_autofree(_overworld)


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
	var pages := _box()._pages
	assert_eq("You got" in pages[-1], player_won, "the reward comes last")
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
