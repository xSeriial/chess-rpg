class_name Inventory
extends RefCounted
## The coins and items of the player.

## Another cosmetic is in use.
signal look_changed

const MAX_MONEY := 999999
const MAX_COUNT := 99

var money := 0:
	set(value):
		money = clampi(value, 0, MAX_MONEY)

## The item on the Select button. Empty if there is none.
var select_item := &""

var _counts: Dictionary[StringName, int] = {}
var _used: Dictionary[Cosmetic.Kind, Cosmetic] = {}


## A negative amount takes items away.
func add(item: StringName, amount := 1) -> void:
	_counts[item] = clampi(count(item) + amount, 0, MAX_COUNT)
	if _counts[item] == 0:
		_counts.erase(item)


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


## The cosmetic of this kind that is in use. Null stands for the normal look.
func used(kind: Cosmetic.Kind) -> Cosmetic:
	return _used.get(kind)


## Uses a cosmetic in place of the one before, or stops using it.
func toggle(cosmetic: Cosmetic) -> void:
	if used(cosmetic.kind) == cosmetic:
		_used.erase(cosmetic.kind)
	else:
		_used[cosmetic.kind] = cosmetic
	look_changed.emit()


## Puts an item on the Select button in place of the one before, or takes it off.
func toggle_select(item: SelectItem) -> void:
	select_item = &"" if select_item == item.id() else item.id()


func to_data() -> Dictionary:
	var counts := {}
	for id in _counts:
		counts[String(id)] = _counts[id]
	var used_ids := _used.values().map(func(item: Cosmetic) -> String: return item.id())
	return {"money": money, "items": counts, "used": used_ids, "select": String(select_item)}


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
	var used_ids: Variant = data.get("used")
	if used_ids is Array:
		for id: Variant in used_ids:
			var cosmetic := (Item.find(id) if id is String else null) as Cosmetic
			if cosmetic and inventory.count(id) > 0:
				inventory._used[cosmetic.kind] = cosmetic
	var select: Variant = data.get("select")
	if select is String and Item.find(select) is SelectItem and inventory.count(select) > 0:
		inventory.select_item = select
	return inventory


static func _read_number(value: Variant, highest: int) -> int:
	return int(clampf(value, 0, highest)) if value is float or value is int else 0
