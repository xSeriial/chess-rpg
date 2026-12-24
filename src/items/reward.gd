class_name Reward
extends Resource
## What the player gets for a win or a solved puzzle.

const MONEY_TEXT: Dialogue = preload("res://src/items/texts/got_money.tres")
const ITEM_TEXT: Dialogue = preload("res://src/items/texts/got_item.tres")

## The coins are a random number from min to max.
@export var min_money := 0
@export var max_money := 0
@export var item: Item


## Puts the reward into the inventory. Returns the pages that tell the player about it.
func give(inventory: Inventory, random: RandomNumberGenerator) -> Array[String]:
	var pages: Array[String] = []
	var money := random.randi_range(min_money, max_money)
	if money > 0:
		inventory.money += money
		pages.append_array(MONEY_TEXT.filled({"money": money}).pages)
	if item:
		inventory.add(item.id())
		pages.append_array(ITEM_TEXT.filled({"item": item.name}).pages)
	return pages
