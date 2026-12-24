class_name GameLanguage
extends RefCounted
## The language the player has chosen. It is a setting of its own and not part of the saved game.
## The texts in English are the keys of the translations next to this file. See docs/LANGUAGES.md.

## The texts in the code and the scenes are in this language.
const ENGLISH := "en"
const TRANSLATION := "res://src/language/%s.po"
## The name of each language in the language itself.
const NAMES: Dictionary[String, String] = {
	ENGLISH: "ENGLISH",
	"de": "DEUTSCH",
	"es": "ESPAÑOL",
}
const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "game"
const KEY := "language"

var _path: String


static func _static_init() -> void:
	for code in NAMES:
		if code != ENGLISH:
			TranslationServer.add_translation(load(TRANSLATION % code) as Translation)


func _init(path := DEFAULT_PATH) -> void:
	_path = path


## Uses the language of the last time. Without one it stays the language of the device.
func restore() -> void:
	var settings := ConfigFile.new()
	if settings.load(_path) != OK:
		return
	var code: Variant = settings.get_value(SECTION, KEY, "")
	if code is String and code in NAMES:
		TranslationServer.set_locale(code as String)


## All texts change at once.
func choose(code: String) -> void:
	TranslationServer.set_locale(code)
	var settings := ConfigFile.new()
	# Other settings in the file stay. There may be no file yet.
	settings.load(_path)
	settings.set_value(SECTION, KEY, code)
	settings.save(_path)


## English if there is no translation for the language of the device.
func current() -> String:
	var code := TranslationServer.get_locale().get_slice("_", 0)
	return code if code in NAMES else ENGLISH
