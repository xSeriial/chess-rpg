class_name StartMenu
extends CanvasLayer
## Menu in the top right corner of the overworld.

signal closed
signal bag_chosen
signal save_chosen
signal buttons_chosen

const ENTRIES: Array[String] = ["BAG", "SAVE", "BUTTONS", "EXIT"]
const SCREEN_WIDTH := 240

@onready var _list: ChoiceList = $List


func open() -> void:
	_list.open(ENTRIES)
	_list.position = Vector2(SCREEN_WIDTH - _list.size.x, 0)
	show()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for action: StringName in [&"button_a", &"button_b", &"button_start"]:
		if Input.is_action_just_pressed_by_event(action, event):
			get_viewport().set_input_as_handled()
			hide()
			var entry := ENTRIES[_list.selected] if action == &"button_a" else "EXIT"
			match entry:
				"BAG":
					bag_chosen.emit()
				"SAVE":
					save_chosen.emit()
				"BUTTONS":
					buttons_chosen.emit()
				_:
					closed.emit()
			return
