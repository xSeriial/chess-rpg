class_name ArtStyle
extends RefCounted
## Which art the player sees: the normal one, or the drafts by an AI. A setting of its own and not
## part of the saved game. A draft replaces the art with the same path below assets/.

const NORMAL := "normal"
const DRAFTS := "drafts"
const NAMES: Dictionary[String, String] = {NORMAL: "CLASSIC", DRAFTS: "AI DRAFTS"}
const DIR := "res://assets/"
const DRAFT_DIR := DIR + "drafts/"
const SECTION := "game"
const KEY := "art"

## The art that has a draft, by its path below DIR. Kept, because a texture that is loaded again
## would have its normal picture.
static var _textures: Dictionary[String, Texture2D] = {}
static var _shown := NORMAL

var _path: String


func _init(path := GameLanguage.DEFAULT_PATH) -> void:
	_path = path


## Shows the art of the last time.
func restore() -> void:
	var settings := ConfigFile.new()
	if settings.load(_path) != OK:
		return
	var style: Variant = settings.get_value(SECTION, KEY, NORMAL)
	if style is String and style in NAMES:
		_show(style as String)


## All pictures change at once.
func choose(style: String) -> void:
	_show(style)
	var settings := ConfigFile.new()
	# Other settings in the file stay. There may be no file yet.
	settings.load(_path)
	settings.set_value(SECTION, KEY, style)
	settings.save(_path)


func current() -> String:
	return _shown


## The file with the picture that is shown for a path below DIR.
static func file_of(path: String) -> String:
	if _shown == DRAFTS and ResourceLoader.exists(DRAFT_DIR + path):
		return DRAFT_DIR + path
	return DIR + path


## The paths of all drafts below DRAFT_DIR, such as "characters/player.png".
static func drafts(folder := "") -> Array[String]:
	var paths: Array[String] = []
	for entry in ResourceLoader.list_directory(DRAFT_DIR + folder):
		if entry.ends_with("/"):
			paths.append_array(drafts(folder + entry))
		else:
			paths.append(folder + entry)
	return paths


## The textures stay the same, so everything that already uses them changes too.
static func _show(style: String) -> void:
	if style == _shown:
		return
	_shown = style
	if _textures.is_empty():
		for path in drafts():
			_textures[path] = load(DIR + path)
	for path in _textures:
		var mode := ResourceLoader.CACHE_MODE_IGNORE
		var shown: Texture2D = ResourceLoader.load(file_of(path), "", mode)
		var picture := RenderingServer.texture_2d_create(shown.get_image())
		RenderingServer.texture_replace(_textures[path].get_rid(), picture)
