class_name ShopStock
extends Resource
## What a shop sells.

## For sale every day.
@export var always: Array[Item] = []
## How many random cosmetics there are each day.
@export_range(1, 6) var cosmetic_count := 3


## The same day always has the same cosmetics, also after loading a game. The special of the day
## before is gone, so there is always something else than yesterday.
func items(day: int) -> Array[Item]:
	var random := _random_for(day)
	var special := _special(day)
	var picked := Inventory.new()
	picked.add(_special(day - 1).id())
	picked.add(special.id())
	var stock: Array[Item] = always.duplicate()
	stock.append(special)
	for i in cosmetic_count - 1:
		var cosmetic := Cosmetic.pick_new(picked, random)
		if cosmetic:
			picked.add(cosmetic.id())
			stock.append(cosmetic)
	return stock


## Even and odd days have their specials from different halves, so the next day has another one.
func _special(day: int) -> Cosmetic:
	var other_half := Inventory.new()
	var cosmetics := Cosmetic.all()
	for i in cosmetics.size():
		if i % 2 != day % 2:
			other_half.add(cosmetics[i].id())
	return Cosmetic.pick_new(other_half, _random_for(day))


func _random_for(day: int) -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = hash("%s %d" % [resource_path, day])
	return random
