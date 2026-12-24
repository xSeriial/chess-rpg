class_name Item
extends Resource
## Something the player can carry in the bag. The files are in src/items/, and the name of the file
## is the id of the item.

const DIR := "res://src/items/"

## At most 20 characters.
@export var name := ""
## What kind of item it is, in capital letters and at most 18 characters.
@export var type := ""
## At most 26 characters.
@export var description := ""
## What it costs in a shop.
@export var price := 0


func id() -> StringName:
	return resource_path.get_file().get_basename()


## Translated.
func type_text() -> String:
	return tr(type)


## False if the player cannot carry or use another one.
func is_wanted(inventory: Inventory) -> bool:
	return inventory.count(id()) < Inventory.MAX_COUNT


## Null if this version of the game does not have the item.
static func find(item_id: StringName) -> Item:
	var path := DIR + item_id + ".tres"
	if not String(item_id).is_valid_filename() or not ResourceLoader.exists(path):
		return null
	return load(path) as Item
