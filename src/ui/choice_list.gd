class_name ChoiceList
extends NinePatchRect
## A frame with one label per row and a cursor that moves with up and down.

const LETTER_SIZE := 8
const ROW_HEIGHT := 16

var selected := 0

var _count := 0

@onready var _labels: Label = $Labels
@onready var _cursor: TextureRect = $Cursor


## The frame grows with the labels. The cursor starts at the first one.
func open(labels: Array[String]) -> void:
	var columns := 0
	for label in labels:
		columns = maxi(columns, label.length())
	_count = labels.size()
	_labels.text = "\n".join(labels)
	size = Vector2(columns * LETTER_SIZE + 24, _count * ROW_HEIGHT + 16)
	_select(0)
	show()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if Input.is_action_just_pressed_by_event(&"pad_up", event):
		_select(selected - 1)
	elif Input.is_action_just_pressed_by_event(&"pad_down", event):
		_select(selected + 1)


func _select(index: int) -> void:
	selected = clampi(index, 0, _count - 1)
	_cursor.position.y = _labels.position.y + selected * ROW_HEIGHT
