extends MapTest
## Buying in the shop of Pawnfield, played with real button presses.

const STOCK: ShopStock = preload("res://src/shop/pawnfield.tres")
const PACK := &"surprise_pack"

var _overworld: Overworld
var _shop: Shop
var _inventory: Inventory


func before_each() -> void:
	_overworld = load("res://src/overworld/overworld.tscn").instantiate()
	_overworld.first_map = "res://src/overworld/maps/pawnfield_shop.tscn"
	add_child_autofree(_overworld)
	map = _overworld.get_node("PawnfieldShop")
	_shop = _overworld.get_node("Shop")
	_inventory = map.inventory


func test_the_player_buys_from_the_shopkeeper() -> void:
	_inventory.money = 700
	_visit()
	assert_false(map.can_process())
	assert_eq(_text("Header/Money"), "700 COINS")
	assert_string_contains(_text("List/Labels"), "SURPRISE PACK".rpad(24) + "300")
	assert_string_contains(_text("Description/Text"), "A: BUY")
	_press(&"button_a")
	assert_string_contains(_said(), "SURPRISE PACK for 300 coins")
	_press_until_choice()
	_press(&"button_a")
	assert_eq(_inventory.money, 400)
	assert_eq(_inventory.count(PACK), 1)
	assert_eq(_text("Header/Money"), "400 COINS")
	assert_eq(_said(), "You got the SURPRISE PACK!")
	_close_text()
	_press(&"button_b")
	assert_false(_shop.visible)
	assert_true(map.can_process())
	assert_false((map.get_node("Player") as Player).is_busy)


func test_no_buys_nothing_and_does_not_move_the_list() -> void:
	_inventory.money = 9999
	_visit()
	_press(&"button_a")
	_press_until_choice()
	_press(&"pad_down")
	assert_eq(_list().selected, 0)
	_press(&"button_a")
	assert_false(_box().visible)
	assert_eq(_inventory.money, 9999)
	assert_eq(_inventory.count(PACK), 0)
	_press(&"pad_down")
	assert_eq(_list().selected, 1, "the list moves again")


func test_without_enough_coins_nothing_is_bought() -> void:
	_inventory.money = 299
	_visit()
	_press(&"button_a")
	assert_string_contains(_said(), "enough coins")
	_close_text()
	assert_eq(_inventory.money, 299)
	assert_eq(_inventory.count(PACK), 0)


func test_an_owned_cosmetic_is_sold_out() -> void:
	_inventory.money = 9999
	var cosmetic := STOCK.items(1)[STOCK.always.size()]
	_visit()
	for i in STOCK.always.size():
		_press(&"pad_down")
	_press(&"button_a")
	_press_until_choice()
	_press(&"button_a")
	_close_text()
	assert_eq(_inventory.count(cosmetic.id()), 1)
	assert_eq(_inventory.money, 9999 - cosmetic.price)
	assert_string_contains(_text("List/Labels"), cosmetic.name.rpad(23) + "SOLD")
	assert_false("BUY" in _text("Description/Text"))
	_press(&"button_a")
	assert_eq(_said(), "This is sold out.")
	assert_eq(_inventory.count(cosmetic.id()), 1)


func test_other_cosmetics_every_day() -> void:
	var yesterday: Array = []
	var seen := {}
	for day in range(1, 121):
		var items := STOCK.items(day)
		var ids := items.slice(STOCK.always.size()).map(
			func(item: Cosmetic) -> StringName: return item.id()
		)
		ids.sort()
		if ids.size() != 3 or ids[0] == ids[1] or ids[1] == ids[2]:
			fail_test("day %d has a cosmetic twice: %s" % [day, ids])
		if ids == yesterday:
			fail_test("day %d is like the day before" % day)
		yesterday = ids
		for id: StringName in ids:
			seen[id] = true
	assert_eq(STOCK.items(1), STOCK.items(1), "the same all day")
	assert_eq(STOCK.items(1).slice(0, STOCK.always.size()), STOCK.always)
	assert_eq(seen.size(), Cosmetic.all().size(), "every cosmetic is for sale one day")


func test_the_shop_uses_the_day_of_the_game() -> void:
	for day: int in [1, 2]:
		map.progress.day = day
		_visit()
		for item in STOCK.items(day):
			assert_string_contains(_text("List/Labels"), item.name)
			_press(&"pad_down")
		_press(&"button_b")


func test_everything_for_sale_has_a_price() -> void:
	for item in STOCK.always:
		assert_gt(item.price, 0, item.name)
	var prices: Dictionary[Cosmetic.Rarity, int] = {}
	for cosmetic in Cosmetic.all():
		assert_eq(cosmetic.price, prices.get_or_add(cosmetic.rarity, cosmetic.price))
	for rarity in range(1, 4):
		assert_gt(prices[rarity], prices[rarity - 1])


func test_the_player_can_leave_the_room() -> void:
	var start := Vector2i((map.get_node("Player") as Player).position) / GridWalker.TILE_SIZE
	assert_everyone_can_be_talked_to(start)
	var exit: Door = map.get_node("Exit")
	assert_has(reachable_cells(start), exit.cell())
	load_map(exit.target_map)
	var door: Door = map.get_node(NodePath(exit.target_door))
	assert_eq(door.target_map, "res://src/overworld/maps/pawnfield_shop.tscn")
	assert_eq(door.target_door, &"Exit")


## Talks to the shopkeeper until the shop opens.
func _visit() -> void:
	(map.get_node("Player") as Player).enter(Vector2i(4, 3), map.is_blocked, Vector2i.UP)
	var choices: Control = map.get_node("DialogueBox/Choices")
	_press(&"button_a")
	for i in 10:
		if not choices.visible:
			_press(&"button_a")
	assert_false(_shop.visible)
	_press(&"button_a")
	assert_true(_shop.visible)


func _press_until_choice() -> void:
	var choices: Control = _box().get_node("Choices")
	for i in 10:
		if not choices.visible:
			_press(&"button_a")
	assert_true(choices.visible)


func _close_text() -> void:
	for i in 10:
		if _box().visible:
			_press(&"button_a")
	assert_false(_box().visible)


## The whole text of the open dialogue on one line.
func _said() -> String:
	assert_true(_box().visible)
	return " ".join(_box()._pages).replace("\n", " ")


func _box() -> DialogueBox:
	return _shop.get_node("DialogueBox")


func _list() -> ChoiceList:
	return _shop.get_node("List")


func _text(path: NodePath) -> String:
	return (_shop.get_node(path) as Label).text


## Sends a real press and release through the engine.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
