extends GutTest

const LETTER := &"scout_letter"

var _inventory: Inventory


func before_each() -> void:
	_inventory = Inventory.new()


func test_starts_empty() -> void:
	assert_eq(_inventory.money, 0)
	assert_eq(_inventory.count(LETTER), 0)
	assert_eq(_inventory.items(), [] as Array[Item])


func test_counts_items_of_the_same_kind() -> void:
	_inventory.add(LETTER)
	_inventory.add(LETTER, 2)
	assert_eq(_inventory.count(LETTER), 3)
	assert_eq(_inventory.items(), [Item.find(LETTER)] as Array[Item])


func test_money_and_items_have_limits() -> void:
	_inventory.money = 5
	_inventory.money -= 10
	assert_eq(_inventory.money, 0)
	_inventory.money = Inventory.MAX_MONEY + 1
	assert_eq(_inventory.money, Inventory.MAX_MONEY)
	_inventory.add(LETTER, Inventory.MAX_COUNT + 1)
	assert_eq(_inventory.count(LETTER), Inventory.MAX_COUNT)
	_inventory.add(LETTER, -Inventory.MAX_COUNT)
	assert_eq(_inventory.items().size(), 0)


func test_survives_json() -> void:
	_inventory.money = 120
	_inventory.add(LETTER, 2)
	_inventory.add(&"from_another_version")
	var data: Dictionary = JSON.parse_string(JSON.stringify(_inventory.to_data()))
	var copy := Inventory.from_data(data)
	assert_eq(copy.money, 120)
	assert_eq(copy.count(LETTER), 2)
	assert_eq(copy.count(&"from_another_version"), 1, "kept for the other version")
	assert_eq(copy.items(), [Item.find(LETTER)] as Array[Item], "but not shown")


func test_wrong_values_are_left_out() -> void:
	for data: Dictionary in [
		{},
		{"money": "much", "items": []},
		{"money": -4, "items": {LETTER: "two"}},
		{"money": null, "items": {LETTER: -1}},
	]:
		var inventory := Inventory.from_data(data)
		assert_eq(inventory.money, 0, str(data))
		assert_eq(inventory.count(LETTER), 0, str(data))
	var rich := Inventory.from_data({"money": INF, "items": {String(LETTER): 1e30}})
	assert_eq(rich.money, Inventory.MAX_MONEY)
	assert_eq(rich.count(LETTER), Inventory.MAX_COUNT)
