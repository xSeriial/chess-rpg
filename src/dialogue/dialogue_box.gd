class_name DialogueBox
extends CanvasLayer
## Text box at the bottom of the screen. Types text letter by letter and offers choices.

signal chosen(choice: DialogueChoice)
signal finished

const TICKS_PER_LETTER := 2

var _dialogue: Dialogue
var _pages: Array[String] = []
var _page := 0
var _ticks := 0

@onready var _frame: NinePatchRect = $Frame
@onready var _text: Label = $Frame/Text
@onready var _arrow: TextureRect = $Frame/Arrow
@onready var _choices: ChoiceList = $Choices


func _ready() -> void:
	set_physics_process(false)


## Translates the texts, if that has not happened yet.
func open(dialogue: Dialogue) -> void:
	_dialogue = dialogue
	var texts: Array[String] = []
	for page in dialogue.pages:
		texts.append(tr(page))
	_pages = TextPager.paginate(texts)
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


func _confirm() -> void:
	if is_physics_processing():
		_complete_page()
	elif _choices.visible:
		_pick(_dialogue.choices[_choices.selected])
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
	for choice in _dialogue.choices:
		labels.append(choice.label)
	_choices.open(labels)
	# On the right above the text box.
	_choices.position = Vector2(_frame.size.x, _frame.position.y) - _choices.size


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
