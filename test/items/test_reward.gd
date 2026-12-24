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


func test_a_reward_can_hold_an_item() -> void:
	var reward := Reward.new()
	reward.item = Item.find(&"scout_letter")
	assert_eq(
		reward.give(_inventory, _random), ["You got the SCOUT LETTER!"] as Array[String], "no coins"
	)
	assert_eq(_inventory.count(&"scout_letter"), 1)


func test_stronger_opponents_give_more_coins() -> void:
	var last := (load("res://src/story/pip/play_choice.tres") as DialogueChoice).reward
	assert_gt(last.min_money, 0)
	for opponent in WEAK_TO_STRONG:
		var npc: NpcData = load("res://src/overworld/npcs/%s.tres" % opponent)
		var reward := npc.dialogue.choices[0].reward
		assert_gt(reward.min_money, last.min_money, opponent)
		assert_gt(reward.max_money, last.max_money, opponent)
		assert_lt(reward.min_money, reward.max_money, opponent)
		last = reward
