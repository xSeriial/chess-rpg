class_name Reward
extends Resource
## What the player gets for a win or a solved puzzle.

const MONEY_TEXT: Dialogue = preload("res://src/items/texts/got_money.tres")
const ITEM_TEXT: Dialogue = preload("res://src/items/texts/got_item.tres")

## The coins are a random number from min to max.
@export var min_money := 0
@export var max_money := 0
@export var item: Item
## How often there is also a random cosmetic, in percent.
@export_range(0, 100) var cosmetic_chance := 0


## Puts the reward into the inventory, with money_factor times the coins. Returns the pages that
## tell the player about it.
func give(inventory: Inventory, random: RandomNumberGenerator, money_factor := 1) -> Array[String]:
	var pages: Array[String] = []
	var money := random.randi_range(min_money, max_money) * money_factor
	if money > 0:
		inventory.money += money
		pages.append_array(MONEY_TEXT.filled({"money": money}).pages)
	if item:
		pages.append_array(_give_item(item, inventory))
	if random.randi_range(1, 100) <= cosmetic_chance:
		var cosmetic := Cosmetic.pick_new(inventory, random)
		if cosmetic:
			pages.append_array(_give_item(cosmetic, inventory))
	return pages


func _give_item(new_item: Item, inventory: Inventory) -> Array[String]:
	inventory.add(new_item.id())
	return ITEM_TEXT.filled({"item": new_item.name}).pages
