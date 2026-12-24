class_name Shop
extends ItemScreen
## Shows what is for sale. A asks and buys.

@export var buy_text := ""
@export var sold_out_text := ""
## {item} and {price} stand for what the player is about to buy. The first choice buys it.
@export var question: Dialogue
@export var not_enough: Dialogue
@export var sold_out: Dialogue

## What the question is about.
var _wanted: Item


func _ready() -> void:
	super()
	_box.chosen.connect(_on_chosen)


func open(items: Array[Item], inventory: Inventory) -> void:
	_show_items(items, inventory)


func _note(item: Item) -> String:
	return str(item.price) if item.is_wanted(_inventory) else sold_out_text


func _action(item: Item) -> String:
	return buy_text if item.is_wanted(_inventory) else ""


func _confirm(item: Item) -> void:
	if not item.is_wanted(_inventory):
		_talk(sold_out)
	elif _inventory.money < item.price:
		_talk(not_enough)
	else:
		_wanted = item
		_talk(question.filled({"item": item.name, "price": item.price}))


func _on_chosen(choice: DialogueChoice) -> void:
	if choice != question.choices[0]:
		return
	_inventory.money -= _wanted.price
	_inventory.add(_wanted.id())
	_refresh()
	_talk(Reward.ITEM_TEXT.filled({"item": _wanted.name}))
