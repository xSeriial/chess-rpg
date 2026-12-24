class_name ChoiceList
extends NinePatchRect
## A frame with one label per row and a cursor that moves with up and down. If there are more
## labels than rows, the list scrolls.

## Also when the list opens. Without labels it is always 0.
signal selection_changed(index: int)

const LETTER_SIZE := 8
const ROW_HEIGHT := 16

var selected := 0

var _entries: Array[String] = []
var _rows := 0
## The label in the first visible row.
var _first := 0

@onready var _labels: Label = $Labels
@onready var _cursor: TextureRect = $Cursor
@onready var _more_above: TextureRect = $MoreAbove
@onready var _more_below: TextureRect = $MoreBelow


## Translates the labels. The frame grows with them, up to the given number of rows. The cursor
## starts at the first one.
func open(labels: Array[String], max_rows := labels.size()) -> void:
	_entries = _translated(labels)
	var columns := 0
	for label in _entries:
		columns = maxi(columns, label.length())
	_rows = maxi(1, mini(labels.size(), max_rows))
	_first = 0
	size = Vector2(columns * LETTER_SIZE + 24, _rows * ROW_HEIGHT + 16)
	_cursor.visible = not labels.is_empty()
	select(0)
	show()


## Changes the text of the labels. Their number and the cursor stay the same.
func relabel(labels: Array[String]) -> void:
	_entries = _translated(labels)
	select(selected)


## Moves the cursor, and scrolls if necessary.
func select(index: int) -> void:
	selected = clampi(index, 0, maxi(0, _entries.size() - 1))
	_first = clampi(_first, selected - _rows + 1, selected)
	_labels.text = "\n".join(_entries.slice(_first, _first + _rows))
	_cursor.position.y = _labels.position.y + (selected - _first) * ROW_HEIGHT
	_more_above.visible = _first > 0
	_more_below.visible = _first + _rows < _entries.size()
	selection_changed.emit(selected)


func _translated(labels: Array[String]) -> Array[String]:
	var translated: Array[String] = []
	for label in labels:
		translated.append(tr(label))
	return translated


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if Input.is_action_just_pressed_by_event(&"pad_up", event):
		select(selected - 1)
	elif Input.is_action_just_pressed_by_event(&"pad_down", event):
		select(selected + 1)
