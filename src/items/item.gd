class_name Item
extends Resource
## Something the player can carry in the bag. The files are in src/items/, and the name of the file
## is the id of the item.

const DIR := "res://src/items/"

## At most 20 characters.
@export var name := ""
## Fits on one page of the text box.
@export_multiline var description := ""


func id() -> StringName:
	return resource_path.get_file().get_basename()


## Null if this version of the game does not have the item.
static func find(item_id: StringName) -> Item:
	var path := DIR + item_id + ".tres"
	if not String(item_id).is_valid_filename() or not ResourceLoader.exists(path):
		return null
	return load(path) as Item
