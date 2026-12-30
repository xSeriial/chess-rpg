class_name GameTexts
extends RefCounted
## Finds the texts of the game that the player reads, for the tests of the translations.

## Strings in resources that are data and not text.
const DATA: Array[String] = ["fen", "moves", "first_map", "target_map", "maps"]
## Texts in constants. The last ones stand in the small panel next to the board.
const LISTS: Array = [
	[TitleScreen.CONTINUE, TitleScreen.NEW_GAME, TitleScreen.LANGUAGE, TitleScreen.ART],
	StartMenu.ENTRIES,
	[ButtonScreen.RESET, ButtonScreen.TOUCH],
	ChessBattle.PROMOTION_LABELS,
	[ChessBattle.THINKING_TEXT, "PUZZLE"],
]

## Where each text is used: the name of the property, or "code".
var texts: Dictionary[String, Array] = {}

var _seen := {}


## Files and folders, also with everything below. What is only there for tests is left out.
func add_path(path: String) -> void:
	if path.get_file().begins_with("test_"):
		return
	if DirAccess.dir_exists_absolute(path):
		for entry in ResourceLoader.list_directory(path):
			add_path(path.path_join(entry))
	elif path.ends_with(".tres"):
		_add_resource(load(path))
	elif path.ends_with(".tscn"):
		_add_scene(load(path))
	elif path.ends_with(".gd"):
		_add_code(path)


func add_lists() -> void:
	for list: Array in LISTS:
		for text: String in list:
			_add(text, "label" if list != LISTS[-1] else "status")
	for label: String in ArtStyle.NAMES.values():
		_add(label, "label")
	for label: String in ButtonSettings.LABELS.values():
		_add(label, "label")
	for rarity: String in Cosmetic.Rarity.keys():
		for kind: String in Cosmetic.Kind.keys():
			_add("%s %s" % [rarity, kind], "type")


func _add_scene(scene: PackedScene) -> void:
	var state := scene.get_state()
	for node in state.get_node_count():
		for property in state.get_node_property_count(node):
			var property_name := String(state.get_node_property_name(node, property))
			_add_value(
				state.get_node_property_value(node, property),
				"label_text" if property_name == "text" else property_name
			)


func _add_resource(resource: Resource) -> void:
	if resource in _seen or resource.get_script() == null:
		return
	_seen[resource] = true
	for property in resource.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_add_value(resource.get(property.name), property.name)


func _add_value(value: Variant, property: String) -> void:
	if property in DATA:
		return
	if value is String:
		_add(value as String, property)
	elif value is Resource:
		_add_resource(value as Resource)
	elif value is Array:
		for element: Variant in value:
			_add_value(element, property)


## Texts that stand directly in tr().
func _add_code(path: String) -> void:
	var call := RegEx.create_from_string('\\btr\\(\\s*"([^"]+)"(?: if .* else "([^"]+)")?')
	var property := "status" if path.begins_with("res://src/chess/") else "code"
	for found in call.search_all(FileAccess.get_file_as_string(path)):
		for group in range(1, found.get_group_count() + 1):
			if found.get_string(group) and "%" not in found.get_string(group):
				_add(found.get_string(group), property)


## Texts without words, such as "{topic}", need no translation.
func _add(text: String, property: String) -> void:
	if RegEx.create_from_string("[A-Za-z]").search(_without_values(text)):
		texts.get_or_add(text, []).append(property)


func _without_values(text: String) -> String:
	return RegEx.create_from_string("\\{\\w+\\}").sub(text, "", true)
