class_name Bag
extends CanvasLayer
## Full screen that shows the coins and items of the player. A uses a cosmetic or stops using it.

signal closed

const VISIBLE_ROWS := 4
const COLUMNS := 27

## {money} stands for the number of coins.
@export var money_text := ""
## Shown in place of a description when there are no items.
@export_multiline var empty_text := ""

@export var used_text := ""
## What A does with the selected cosmetic.
@export var use_text := ""
@export var stop_text := ""

var _inventory: Inventory
var _items: Array[Item] = []

@onready var _money: Label = $Header/Money
@onready var _list: ChoiceList = $List
@onready var _description: Label = $Description/Text


func _ready() -> void:
	_list.selection_changed.connect(_describe)


func open(inventory: Inventory) -> void:
	_inventory = inventory
	_items = inventory.items()
	_money.text = money_text.format({"money": inventory.money})
	var frame := _list.size
	_list.open(_labels(), VISIBLE_ROWS)
	_list.size = frame
	show()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if Input.is_action_just_pressed_by_event(&"button_a", event):
		_use_selected()
		return
	for action: StringName in [&"button_b", &"button_start"]:
		if Input.is_action_just_pressed_by_event(action, event):
			get_viewport().set_input_as_handled()
			hide()
			closed.emit()
			return


func _describe(index: int) -> void:
	var text := _items[index].description if _items else empty_text
	var cosmetic := (_items[index] if _items else null) as Cosmetic
	if cosmetic:
		var action := stop_text if _is_used(cosmetic) else use_text
		text = _spread(cosmetic.title(), action, TextPager.COLUMNS) + "\n" + text
		_description.text = text
	else:
		_description.text = "\n".join(TextPager.wrap_lines(text))


func _use_selected() -> void:
	var cosmetic := (_items[_list.selected] if _items else null) as Cosmetic
	if cosmetic:
		_inventory.toggle(cosmetic)
		_list.relabel(_labels())


func _labels() -> Array[String]:
	var labels: Array[String] = []
	for item in _items:
		var note := "x%d" % _inventory.count(item.id())
		if item is Cosmetic:
			note = used_text if _is_used(item) else ""
		labels.append(_spread(item.name, note, COLUMNS))
	return labels


func _is_used(cosmetic: Cosmetic) -> bool:
	return _inventory.used(cosmetic.kind) == cosmetic


## Fills the space between two texts, so that they reach both ends of a line.
func _spread(left: String, right: String, columns: int) -> String:
	return left.rpad(columns - right.length()) + right
