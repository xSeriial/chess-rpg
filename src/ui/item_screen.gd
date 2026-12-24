@abstract class_name ItemScreen
extends CanvasLayer
## Full screen with the coins of the player, a list of items and the description of the selected
## one. Texts open in front of the description.

signal closed

const VISIBLE_ROWS := 4
const COLUMNS := 27

## {money} stands for the number of coins.
@export var money_text := ""
## Shown in place of a description when there are no items.
@export var empty_text := ""

var _inventory: Inventory
var _items: Array[Item] = []

@onready var _money: Label = $Header/Money
@onready var _list: ChoiceList = $List
@onready var _description: Label = $Description/Text
@onready var _box: DialogueBox = $DialogueBox


func _ready() -> void:
	_list.selection_changed.connect(_describe)
	_box.finished.connect(_list.set_process_unhandled_input.bind(true))


## Stands behind the name of the item in the list.
@abstract func _note(item: Item) -> String

## Says what A does with the item. Empty if it does nothing.
@abstract func _action(item: Item) -> String

@abstract func _confirm(item: Item) -> void


func _show_items(items: Array[Item], inventory: Inventory) -> void:
	_inventory = inventory
	_items = items
	_show_money()
	var frame := _list.size
	_list.open(_labels(), VISIBLE_ROWS)
	_list.size = frame
	show()


## Call this when the notes or the coins have changed.
func _refresh() -> void:
	_show_money()
	_list.relabel(_labels())


func _talk(dialogue: Dialogue) -> void:
	_list.set_process_unhandled_input(false)
	_box.open(dialogue)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _box.visible:
		return
	if Input.is_action_just_pressed_by_event(&"button_a", event):
		get_viewport().set_input_as_handled()
		if _items:
			_confirm(_items[_list.selected])
		return
	for action: StringName in [&"button_b", &"button_start"]:
		if Input.is_action_just_pressed_by_event(action, event):
			get_viewport().set_input_as_handled()
			hide()
			closed.emit()
			return


func _describe(index: int) -> void:
	if _items.is_empty():
		_description.text = tr(empty_text)
		return
	var item := _items[index]
	var first_line := _spread(item.type_text(), tr(_action(item)), TextPager.COLUMNS)
	_description.text = first_line + "\n" + tr(item.description)


func _show_money() -> void:
	_money.text = tr(money_text).format({"money": _inventory.money})


func _labels() -> Array[String]:
	var labels: Array[String] = []
	for item in _items:
		labels.append(_spread(tr(item.name), tr(_note(item)), COLUMNS))
	return labels


## Fills the space between two texts, so that they reach both ends of a line.
func _spread(left: String, right: String, columns: int) -> String:
	return left.rpad(columns - right.length()) + right
