extends GutTest
## The bag, opened from the start menu with real button presses.

var _overworld: Overworld
var _map: OverworldMap
var _menu: StartMenu
var _bag: Bag


func before_each() -> void:
	_overworld = load("res://src/overworld/overworld.tscn").instantiate()
	_overworld.first_map = "res://src/overworld/maps/test_map.tscn"
	add_child_autofree(_overworld)
	_map = _overworld.get_node("TestMap")
	_menu = _overworld.get_node("StartMenu")
	_bag = _overworld.get_node("Bag")


func test_shows_coins_items_and_a_description() -> void:
	_map.inventory.money = 1250
	_map.inventory.add(&"scout_letter", 2)
	_open()
	assert_eq(_text("Header/Money"), "1250 COINS")
	assert_eq(_text("List/Labels"), "SCOUT LETTER".rpad(25) + "x2")
	var description := Item.find(&"scout_letter").description
	assert_eq(_text("Description/Text").replace("\n", " "), description)


func test_an_empty_bag_says_so() -> void:
	_open()
	assert_eq(_text("Header/Money"), "0 COINS")
	assert_eq(_text("List/Labels"), "")
	assert_false((_bag.get_node("List/Cursor") as Control).visible)
	assert_eq(_text("Description/Text"), _bag.empty_text)
	_press(&"pad_down")
	assert_eq(_text("Description/Text"), _bag.empty_text)


func test_scrolls_through_more_items_than_fit() -> void:
	_open()
	var items: Array[Item] = []
	var labels: Array[String] = []
	for i in 7:
		var item := Item.new()
		item.description = "Number %d" % i
		items.append(item)
		labels.append("ITEM %d" % i)
	_bag._items = items
	(_bag.get_node("List") as ChoiceList).open(labels, Bag.VISIBLE_ROWS)
	for i in 7:
		assert_eq(_text("Description/Text"), "Number %d" % i)
		assert_string_contains(_text("List/Labels"), "ITEM %d" % i)
		_press(&"pad_down")


func test_covers_the_whole_screen() -> void:
	for amount in 2:
		_open()
		var covered := Rect2()
		for part: String in ["Header", "List", "Description"]:
			var rect := (_bag.get_node(part) as Control).get_rect()
			assert_eq(rect.position, Vector2(0, covered.end.y), part)
			covered = covered.merge(rect)
		assert_eq(covered, Rect2(0, 0, 240, 160))
		_press(&"button_b")
		_press(&"button_b")
		_map.inventory.add(&"scout_letter")


func test_b_and_start_lead_back_to_the_menu() -> void:
	for action: StringName in [&"button_b", &"button_start"]:
		_open()
		assert_false(_menu.visible)
		_press(&"button_a")
		assert_true(_bag.visible)
		_press(action)
		assert_false(_bag.visible, action)
		assert_true(_menu.visible, action)
		assert_false(_map.can_process())
		_press(&"button_b")
		assert_true(_map.can_process())


func _open() -> void:
	_press(&"button_start")
	simulate(_map.get_node("Player"), 1, 0.0)
	assert_true(_menu.visible)
	_press(&"button_a")
	assert_true(_bag.visible)


func _text(path: NodePath) -> String:
	return (_bag.get_node(path) as Label).text


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
