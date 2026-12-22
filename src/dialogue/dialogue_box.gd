class_name DialogueBox
extends CanvasLayer
## Text box at the bottom of the screen. Types text letter by letter and offers choices.

signal chosen(choice: DialogueChoice)
signal finished

const TICKS_PER_LETTER := 2
const LETTER_SIZE := 8
const ROW_HEIGHT := 16

var _dialogue: Dialogue
var _pages: Array[String] = []
var _page := 0
var _ticks := 0
var _selected := 0

@onready var _frame: NinePatchRect = $Frame
@onready var _text: Label = $Frame/Text
@onready var _arrow: TextureRect = $Frame/Arrow
@onready var _choices: NinePatchRect = $Choices
@onready var _labels: Label = $Choices/Labels
@onready var _cursor: TextureRect = $Choices/Cursor


func _ready() -> void:
	set_physics_process(false)


func open(dialogue: Dialogue) -> void:
	_dialogue = dialogue
	_pages = TextPager.paginate(dialogue.pages)
	show()
	_show_page(0)


func _physics_process(_delta: float) -> void:
	_ticks += 1
	if _ticks % TICKS_PER_LETTER == 0:
		_text.visible_characters += 1
	if _text.visible_characters >= _text.text.length():
		_complete_page()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if Input.is_action_just_pressed_by_event(&"button_a", event):
		get_viewport().set_input_as_handled()
		_confirm()
	elif _choices.visible:
		if Input.is_action_just_pressed_by_event(&"pad_up", event):
			_select(_selected - 1)
		elif Input.is_action_just_pressed_by_event(&"pad_down", event):
			_select(_selected + 1)


func _confirm() -> void:
	if is_physics_processing():
		_complete_page()
	elif _choices.visible:
		_pick(_dialogue.choices[_selected])
	else:
		_show_page(_page + 1)


func _show_page(page: int) -> void:
	_arrow.hide()
	_choices.hide()
	if page >= _pages.size():
		_close()
		return
	_page = page
	_ticks = 0
	_text.text = _pages[page]
	_text.visible_characters = 0
	set_physics_process(true)


func _complete_page() -> void:
	set_physics_process(false)
	_text.visible_characters = -1
	if _page == _pages.size() - 1 and _dialogue.choices:
		_show_choices()
	else:
		_arrow.show()


func _show_choices() -> void:
	var labels: Array[String] = []
	var columns := 0
	for choice in _dialogue.choices:
		labels.append(choice.label)
		columns = maxi(columns, choice.label.length())
	_labels.text = "\n".join(labels)
	# The frame grows with the labels and sits on the right above the text box.
	_choices.size = Vector2(columns * LETTER_SIZE + 24, labels.size() * ROW_HEIGHT + 16)
	_choices.position = Vector2(_frame.size.x, _frame.position.y) - _choices.size
	_select(0)
	_choices.show()


func _select(index: int) -> void:
	_selected = clampi(index, 0, _dialogue.choices.size() - 1)
	_cursor.position.y = _labels.position.y + _selected * ROW_HEIGHT


func _pick(choice: DialogueChoice) -> void:
	if choice.next:
		open(choice.next)
		chosen.emit(choice)
		return
	hide()
	chosen.emit(choice)
	# A listener may have opened the next dialogue already.
	if not visible:
		finished.emit()


func _close() -> void:
	hide()
	finished.emit()
