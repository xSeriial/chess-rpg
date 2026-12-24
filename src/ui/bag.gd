class_name Bag
extends CanvasLayer
## Full screen that shows the coins and items of the player.

signal closed

const VISIBLE_ROWS := 4
const COLUMNS := 27

## {money} stands for the number of coins.
@export var money_text := ""
## Shown in place of a description when there are no items.
@export_multiline var empty_text := ""

var _items: Array[Item] = []

@onready var _money: Label = $Header/Money
@onready var _list: ChoiceList = $List
@onready var _description: Label = $Description/Text


func _ready() -> void:
	_list.selection_changed.connect(_describe)


func open(inventory: Inventory) -> void:
	_items = inventory.items()
	_money.text = money_text.format({"money": inventory.money})
	var labels: Array[String] = []
	for item in _items:
		var count := "x%d" % inventory.count(item.id())
		labels.append(item.name.rpad(COLUMNS - count.length()) + count)
	var frame := _list.size
	_list.open(labels, VISIBLE_ROWS)
	_list.size = frame
	show()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for action: StringName in [&"button_b", &"button_start"]:
		if Input.is_action_just_pressed_by_event(action, event):
			get_viewport().set_input_as_handled()
			hide()
			closed.emit()
			return


func _describe(index: int) -> void:
	var text := _items[index].description if _items else empty_text
	_description.text = "\n".join(TextPager.wrap_lines(text))
