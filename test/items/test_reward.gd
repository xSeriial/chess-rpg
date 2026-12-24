extends GutTest

const WEAK_TO_STRONG: Array[String] = ["marlo", "ivy", "otto", "vera"]

var _inventory := Inventory.new()
var _random := RandomNumberGenerator.new()


func before_each() -> void:
	_inventory = Inventory.new()
	_random.seed = 1


func test_the_coins_are_random_between_the_limits() -> void:
	var reward := Reward.new()
	reward.min_money = 3
	reward.max_money = 6
	var amounts := {}
	for i in 100:
		var before := _inventory.money
		var pages := reward.give(_inventory, _random)
		var money := _inventory.money - before
		assert_eq(pages, ["You got %d coins!" % money] as Array[String])
		amounts[money] = true
	var found := amounts.keys()
	found.sort()
	assert_eq(found, [3, 4, 5, 6])


func test_a_factor_multiplies_only_the_coins() -> void:
	var reward := Reward.new()
	reward.min_money = 5
	reward.max_money = 5
	reward.item = Item.find(&"scout_letter")
	var pages := reward.give(_inventory, _random, 2)
	assert_eq(_inventory.money, 10)
	assert_eq(_inventory.count(&"scout_letter"), 1)
	assert_eq(pages[0], "You got 10 coins!")


func test_a_reward_can_hold_an_item() -> void:
	var reward := Reward.new()
	reward.item = Item.find(&"scout_letter")
	assert_eq(
		reward.give(_inventory, _random), ["You got the SCOUT LETTER!"] as Array[String], "no coins"
	)
	assert_eq(_inventory.count(&"scout_letter"), 1)


func test_a_reward_can_hold_a_random_cosmetic() -> void:
	var reward := Reward.new()
	assert_eq(reward.give(_inventory, _random).size(), 0, "never without a chance")
	reward.cosmetic_chance = 100
	var pages := reward.give(_inventory, _random)
	assert_eq(_inventory.items().size(), 1)
	assert_true(_inventory.items()[0] is Cosmetic)
	assert_eq(pages, ["You got the %s!" % _inventory.items()[0].name] as Array[String])
	for cosmetic in Cosmetic.all():
		if _inventory.count(cosmetic.id()) == 0:
			_inventory.add(cosmetic.id())
	assert_eq(reward.give(_inventory, _random).size(), 0, "nothing new is left")


func test_the_chance_for_a_cosmetic_is_in_percent() -> void:
	var reward := Reward.new()
	reward.cosmetic_chance = 20
	var count := 0
	for i in 1000:
		count += reward.give(Inventory.new(), _random).size()
	assert_between(count, 150, 250)


func test_stronger_opponents_give_more() -> void:
	var last := (load("res://src/story/pip/play_choice.tres") as DialogueChoice).reward
	assert_gt(last.min_money, 0)
	for opponent in WEAK_TO_STRONG:
		var npc: NpcData = load("res://src/overworld/npcs/%s.tres" % opponent)
		var reward := npc.dialogue.choices[0].reward
		assert_gt(reward.min_money, last.min_money, opponent)
		assert_gt(reward.max_money, last.max_money, opponent)
		assert_lt(reward.min_money, reward.max_money, opponent)
		assert_gt(reward.cosmetic_chance, last.cosmetic_chance, opponent)
		last = reward


func test_all_amounts_are_in_one_folder() -> void:
	var folder := "res://src/items/rewards/"
	for file in DirAccess.get_files_at(folder):
		assert_true(load(folder + file) is Reward, file)
	for path in _files("res://src"):
		if path.get_extension() in ["tres", "tscn"] and not path.begins_with(folder):
			assert_false("max_money = " in FileAccess.get_file_as_string(path), path)


func _files(dir: String) -> Array[String]:
	var files: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		files.append(dir.path_join(file))
	for child in DirAccess.get_directories_at(dir):
		files.append_array(_files(dir.path_join(child)))
	return files
