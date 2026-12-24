extends MapTest
## A class with the teacher, played with real button presses.

const TEACHER: NpcData = preload("res://src/overworld/npcs/teacher.tres")
const TEACHER_FRONT := Vector2i(5, 3)

var _player: Player
var _box: DialogueBox
var _choices: ChoiceList


func before_each() -> void:
	load_map("res://src/overworld/maps/classroom.tscn")
	_player = map.get_node("Player")
	_box = map.get_node("DialogueBox")
	_choices = _box.get_node("Choices")


func test_everyone_can_be_talked_to() -> void:
	var start := Vector2i(_player.position) / GridWalker.TILE_SIZE
	assert_everyone_can_be_talked_to(start)
	assert_has(reachable_cells(start), (map.get_node("Exit") as Door).cell())


func test_the_school_opens_after_the_win_against_the_friend() -> void:
	var choice: DialogueChoice = load("res://src/story/pip/play_choice.tres")
	load_map("res://src/overworld/maps/home_town.tscn")
	var door: Door = map.get_node("SchoolDoor")
	assert_true(map.is_blocked(door.cell()))
	assert_not_null(door.locked_dialogue)
	map.progress.complete(choice.win_step)
	assert_false(map.is_blocked(door.cell()))


func test_a_class_ends_after_three_right_answers() -> void:
	_talk_until_the_choice()
	_press(&"button_a")
	for i in Quiz.LENGTH:
		assert_false(map.progress.is_complete(StoryProgress.CLASS_STEP))
		_talk_until_the_choice()
		_pick(true)
	assert_true(map.progress.is_complete(StoryProgress.CLASS_STEP))
	assert_true(_box.visible, "the teacher says that the class is passed")
	assert_true(_player.is_busy)
	for i in 20:
		if _box.visible:
			_press(&"button_a")
	assert_false(_player.is_busy)
	_press(&"button_a")
	assert_eq(_text(), TextPager.paginate(TEACHER.later_dialogue.pages)[0])


func test_the_subject_is_picked_at_random() -> void:
	var subjects := {}
	for i in 30:
		load_map("res://src/overworld/maps/classroom.tscn")
		_box = map.get_node("DialogueBox")
		_box.chosen.emit(TEACHER.dialogue.choices[0])
		_press(&"button_a")
		subjects[_text()] = true
		map.free()
	assert_gt(subjects.size(), 1)


func test_a_wrong_answer_asks_again() -> void:
	_talk_until_the_choice()
	_press(&"button_a")
	_talk_until_the_choice()
	var question := _text()
	_pick(false)
	assert_true(_box.visible)
	_talk_until_the_choice()
	assert_eq(_text(), question)


func test_the_player_can_come_back_later() -> void:
	_talk_until_the_choice()
	_press(&"pad_down")
	_press(&"button_a")
	assert_false(_box.visible)
	assert_false(_player.is_busy)
	assert_false(map.progress.is_complete(StoryProgress.CLASS_STEP))


## Picks the right or a wrong answer to the question on the screen.
func _pick(is_right: bool) -> void:
	var labels := (_choices.get_node("Labels") as Label).text.split("\n")
	var index := labels.find(_right_answer())
	assert_gt(index, -1)
	if not is_right:
		index = (index + 1) % labels.size()
	for i in index:
		_press(&"pad_down")
	_press(&"button_a")


func _right_answer() -> String:
	for school_class in TEACHER.dialogue.choices[0].classes:
		for question in school_class.questions:
			if TextPager.paginate([question.text])[0] == _text():
				return question.right_answer
	return ""


func _talk_until_the_choice() -> void:
	if not _box.visible:
		_player.enter(TEACHER_FRONT, map.is_blocked, Vector2i.UP)
	for i in 30:
		if not _choices.visible:
			_press(&"button_a")
	assert_true(_choices.visible)


func _text() -> String:
	return (_box.get_node("Frame/Text") as Label).text


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
