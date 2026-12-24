class_name Inventory
extends RefCounted
## The coins and items of the player.

const MAX_MONEY := 999999
const MAX_COUNT := 99

var money := 0:
	set(value):
		money = clampi(value, 0, MAX_MONEY)

var _counts: Dictionary[StringName, int] = {}


func add(item: StringName, amount := 1) -> void:
	_counts[item] = clampi(count(item) + amount, 0, MAX_COUNT)


func count(item: StringName) -> int:
	return _counts.get(item, 0)


## In the order in which the player found them. Items this version does not know are left out.
func items() -> Array[Item]:
	var found: Array[Item] = []
	for id in _counts:
		var item := Item.find(id)
		if item:
			found.append(item)
	return found


func to_data() -> Dictionary:
	var counts := {}
	for id in _counts:
		counts[String(id)] = _counts[id]
	return {"money": money, "items": counts}


## Values that are missing or wrong are left out. Items this version does not know are kept.
static func from_data(data: Dictionary) -> Inventory:
	var inventory := Inventory.new()
	inventory.money = _read_number(data.get("money"), MAX_MONEY)
	var counts: Variant = data.get("items")
	if counts is Dictionary:
		for id: Variant in counts:
			var amount := _read_number(counts[id], MAX_COUNT)
			if id is String and amount > 0:
				inventory.add(id, amount)
	return inventory


static func _read_number(value: Variant, highest: int) -> int:
	return int(clampf(value, 0, highest)) if value is float or value is int else 0
