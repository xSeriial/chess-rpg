class_name ShopStock
extends Resource
## What a shop sells.

## For sale every day.
@export var always: Array[Item] = []
## How many random cosmetics there are each day.
@export var cosmetic_count := 3


## The same day always has the same cosmetics, also after loading a game.
func items(day: int) -> Array[Item]:
	var random := RandomNumberGenerator.new()
	random.seed = hash("%s %d" % [resource_path, day])
	var stock: Array[Item] = always.duplicate()
	var picked := Inventory.new()
	for i in cosmetic_count:
		var cosmetic := Cosmetic.pick_new(picked, random)
		if cosmetic:
			picked.add(cosmetic.id())
			stock.append(cosmetic)
	return stock
