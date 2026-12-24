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
	var letter := Item.find(&"scout_letter")
	assert_eq(_line("Description/Text", 0).strip_edges(), letter.type)
	assert_eq(_line("Description/Text", 1), letter.description)


func test_an_empty_bag_says_so() -> void:
	_open()
	assert_eq(_text("Header/Money"), "0 COINS")
	assert_eq(_text("List/Labels"), "")
	assert_false((_bag.get_node("List/Cursor") as Control).visible)
	assert_eq(_text("Description/Text"), _bag.empty_text)
	_press(&"pad_down")
	assert_eq(_text("Description/Text"), _bag.empty_text)


func test_scrolls_through_more_items_than_fit() -> void:
	var cosmetics := Cosmetic.all()
	assert_gt(cosmetics.size(), Bag.VISIBLE_ROWS)
	for cosmetic in cosmetics:
		_map.inventory.add(cosmetic.id())
	_open()
	for cosmetic in cosmetics:
		assert_string_contains(_text("Description/Text"), cosmetic.description)
		assert_string_contains(_text("List/Labels"), cosmetic.name)
		_press(&"pad_down")


func test_a_uses_a_cosmetic_and_stops_using_it() -> void:
	for id: StringName in [&"scout_letter", &"clothes_red_cap", &"clothes_scarf"]:
		_map.inventory.add(id)
	var clothes: Sprite2D = _map.get_node("Player/Clothes")
	assert_false(clothes.visible)
	_open()
	_press(&"button_a")
	assert_eq(_line("List/Labels", 0), "SCOUT LETTER".rpad(25) + "x1", "nothing happens")
	_press(&"pad_down")
	assert_eq(_line("Description/Text", 0), "COMMON CLOTHES".rpad(20) + "A: USE")
	_press(&"button_a")
	assert_eq(_line("List/Labels", 1), "RED CAP".rpad(25) + "ON")
	assert_eq(_line("Description/Text", 0), "COMMON CLOTHES".rpad(19) + "A: STOP")
	assert_true(clothes.visible)
	assert_eq(clothes.texture, (Item.find(&"clothes_red_cap") as Cosmetic).picture)
	_press(&"pad_down")
	_press(&"button_a")
	assert_eq(_line("List/Labels", 1).strip_edges(), "RED CAP", "one at a time")
	assert_eq(_line("List/Labels", 2), "SCARF".rpad(25) + "ON")
	_press(&"button_a")
	assert_false(clothes.visible)


func test_opens_a_surprise_pack() -> void:
	_map.inventory.add(&"scout_letter")
	_map.inventory.add(&"surprise_pack", 2)
	_open()
	_press(&"pad_down")
	assert_string_contains(_line("Description/Text", 0), "A: OPEN")
	_press(&"button_a")
	var box: DialogueBox = _bag.get_node("DialogueBox")
	assert_true(box.visible)
	assert_string_contains(box._pages[0], "You got the")
	assert_eq(_map.inventory.items().size(), 3, "letter, pack and cosmetic")
	assert_string_contains(_line("Description/Text", 0), "A: OPEN", "still selected")
	assert_eq(_line("List/Labels", 1), "SURPRISE PACK".rpad(25) + "x1")
	_press(&"button_b")
	assert_true(_bag.visible, "the text is still open")
	_close_text(box)

	for cosmetic in Cosmetic.missing(_map.inventory):
		_map.inventory.add(cosmetic.id())
	_press(&"button_a")
	assert_eq(box._dialogue, _bag.nothing_new)
	assert_eq(_map.inventory.count(&"surprise_pack"), 1)
	_close_text(box)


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


func _close_text(box: DialogueBox) -> void:
	for i in 10:
		if box.visible:
			_press(&"button_a")
	assert_false(box.visible)


func _line(path: NodePath, line: int) -> String:
	return _text(path).split("\n")[line]


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
