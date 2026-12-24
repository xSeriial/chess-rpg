class_name Bag
extends ItemScreen
## Shows what the player carries. A uses a cosmetic or stops using it, opens surprise packs, and
## puts an item on the Select button.

@export var used_text := ""
@export var use_text := ""
@export var stop_text := ""
@export var open_text := ""
## Said when there is nothing new in a pack.
@export var nothing_new: Dialogue

var _random := RandomNumberGenerator.new()


func open(inventory: Inventory) -> void:
	_show_items(inventory.items(), inventory)


func _note(item: Item) -> String:
	if item is SelectItem:
		return used_text if _inventory.select_item == item.id() else ""
	if item is Cosmetic:
		return used_text if _is_used(item) else ""
	return "x%d" % _inventory.count(item.id())


func _action(item: Item) -> String:
	if item is SelectItem:
		return stop_text if _inventory.select_item == item.id() else use_text
	if item is Cosmetic:
		return stop_text if _is_used(item) else use_text
	return open_text if item is SurprisePack else ""


func _confirm(item: Item) -> void:
	if item is Cosmetic:
		_inventory.toggle(item as Cosmetic)
		_refresh()
	elif item is SelectItem:
		_inventory.toggle_select(item as SelectItem)
		_refresh()
	elif item is SurprisePack:
		_open_pack(item as SurprisePack)


func _open_pack(pack: SurprisePack) -> void:
	var pages := pack.open(_inventory, _random)
	if pages:
		var selected := _list.selected
		open(_inventory)
		_list.select(selected)
		_talk(Dialogue.new().extended(pages))
	else:
		_talk(nothing_new)


func _is_used(cosmetic: Cosmetic) -> bool:
	return _inventory.used(cosmetic.kind) == cosmetic
