extends SchoolTest
## The match against the best player in school, and the talent scout.

const STEP := &"beat_vera"


func test_vera_is_stronger_than_the_other_students() -> void:
	var vera := _opponent("Vera")
	for student: String in ["Marlo", "Ivy", "Otto"]:
		var other := _opponent(student)
		assert_gt(vera.depth, other.depth, student)
		assert_lt(vera.mistake_chance, other.mistake_chance, student)
		assert_lt(vera.carelessness, other.carelessness, student)


func test_the_scout_is_not_there_before_the_win() -> void:
	var scout: Npc = _map().get_node("Scout")
	assert_false(scout.visible)
	assert_false(_map().is_blocked(scout.cell()))
	_stand_at(scout.cell() + Vector2i.DOWN)
	_press(&"button_a")
	assert_false(_box().visible, "nobody to talk to")


func test_a_win_brings_the_scout_for_good() -> void:
	_play_against("Vera", true)
	assert_true(_map().progress.is_complete(STEP))
	assert_eq(_map().inventory.count(&"scout_letter"), 1)
	assert_between(_map().inventory.money, 300, 500)
	var money := _map().inventory.money
	_assert_after_the_win()
	_go_to(&"Exit", "classroom")
	_map().progress.start_next_day()
	_map().progress.complete(StoryProgress.CLASS_STEP)
	_go_to(&"ClubDoor", "chess_club")
	_assert_after_the_win()
	assert_eq(_map().inventory.money, money, "outlives the map")
	assert_eq(_map().inventory.count(&"scout_letter"), 1)


func test_without_a_win_the_player_can_try_again_tomorrow() -> void:
	_play_against("Vera", false)
	assert_false((_map().get_node("Scout") as Npc).visible)
	assert_eq(_map().inventory.to_data(), Inventory.new().to_data(), "a loss gives nothing")
	for student: String in ["Vera", "Ivy"]:
		assert_false(_talk_to(student), student + " does not play again today")
	_map().progress.start_next_day()
	assert_true(_talk_to("Vera"))


func _assert_after_the_win() -> void:
	var scout: Npc = _map().get_node("Scout")
	assert_true(scout.visible)
	assert_true(_map().is_blocked(scout.cell()))
	assert_false(_talk_to("Scout"))
	var vera: Npc = _map().get_node("Vera")
	assert_eq(
		vera.interact(Vector2i.UP, _map().progress, _map().inventory), vera.data.last_dialogue
	)


func _opponent(student: String) -> ChessOpponent:
	return (_map().get_node(student) as Npc).data.dialogue.choices[0].opponent
