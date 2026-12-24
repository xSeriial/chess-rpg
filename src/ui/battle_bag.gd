class_name BattleBag
extends ItemScreen
## Shows the items that help in a game of chess. A picks one.

signal picked(item: BattleItem)

@export var use_text := ""


func open(inventory: Inventory) -> void:
	_show_items(
		inventory.items().filter(func(item: Item) -> bool: return item is BattleItem), inventory
	)


func _note(item: Item) -> String:
	return "x%d" % _inventory.count(item.id())


func _action(_item: Item) -> String:
	return use_text


func _confirm(item: Item) -> void:
	hide()
	picked.emit(item as BattleItem)
