class_name Main
extends Node
## Shows the game in the middle of the window. The touch buttons use the space around it.

const PICTURE_SIZE := Vector2i(240, 160)
const OVERWORLD: PackedScene = preload("res://src/overworld/overworld.tscn")

## Can be replaced before the game enters the tree.
var save_file := SaveFile.new()
## Can be replaced before the game enters the tree.
var language := GameLanguage.new()
## Can be replaced before the game enters the tree.
var art := ArtStyle.new()
## Can be replaced before the game enters the tree.
var buttons := ButtonSettings.new()
## Can be replaced before the game enters the tree.
var touch_settings := TouchSettings.new()

@onready var _picture: SubViewportContainer = $Picture
@onready var _screen: SubViewport = $Picture/Screen
@onready var _title: TitleScreen = $Picture/Screen/TitleScreen
@onready var _touch: TouchControls = $TouchControls
@onready var _touch_editor: TouchEditor = $TouchEditor


func _ready() -> void:
	language.restore()
	art.restore()
	buttons.restore()
	touch_settings.restore()
	_touch.settings = touch_settings
	_title.language = language
	_title.art = art
	_title.has_save = save_file.exists()
	_title.start_pressed.connect(_on_start_pressed, CONNECT_ONE_SHOT)
	get_window().size_changed.connect(_on_size_changed)
	_on_size_changed()


## How many pixels of the game fit into a window when they are as large as possible. The picture
## alone would leave the space around it out of reach for the touch buttons.
static func pixels_in(window_size: Vector2i) -> Vector2i:
	var fitting := window_size / PICTURE_SIZE
	return (window_size / maxi(1, mini(fitting.x, fitting.y))).max(PICTURE_SIZE)


## Takes the size of the window in pixels of the game.
func arrange(window_size: Vector2i) -> void:
	var picture := Rect2i((window_size - PICTURE_SIZE) / 2, PICTURE_SIZE)
	_picture.position = picture.position
	_touch_editor.position = picture.position
	_touch.arrange(window_size, picture)


func _on_size_changed() -> void:
	var pixels := pixels_in(get_window().size)
	# Setting it emits size_changed again.
	if get_window().content_scale_size != pixels:
		get_window().content_scale_size = pixels
	arrange(pixels)


func _on_start_pressed(is_continued: bool) -> void:
	_title.queue_free()
	var overworld: Overworld = OVERWORLD.instantiate()
	overworld.save_file = save_file
	overworld.buttons = buttons
	overworld.touch_editor_requested.connect(_on_touch_editor_requested)
	if is_continued:
		overworld.save = save_file.read()
	_screen.add_child(overworld)


func _on_touch_editor_requested() -> void:
	_touch_editor.open(_touch, _on_size_changed)
