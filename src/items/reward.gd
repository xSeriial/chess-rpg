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


## Puts the reward into the inventory. Returns the pages that tell the player about it.
func give(inventory: Inventory, random: RandomNumberGenerator) -> Array[String]:
	var pages: Array[String] = []
	var money := random.randi_range(min_money, max_money)
	if money > 0:
		inventory.money += money
		pages.append_array(MONEY_TEXT.filled({"money": money}).pages)
	var items: Array[Item] = []
	if item:
		items.append(item)
	if random.randi_range(1, 100) <= cosmetic_chance:
		var cosmetic := Cosmetic.pick_new(inventory, random)
		if cosmetic:
			items.append(cosmetic)
	for new_item in items:
		inventory.add(new_item.id())
		pages.append_array(ITEM_TEXT.filled({"item": new_item.name}).pages)
	return pages
