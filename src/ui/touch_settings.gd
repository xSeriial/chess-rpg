class_name TouchSettings
extends RefCounted
## Where the player has put the touch buttons, and how large they are. A setting of its own and not
## part of the saved game. Only has the buttons that the player has changed.

const SECTION := "touch"
## The file has the size compared to the normal one, from 1 to 2.
const LAST_STEP := 3

## The centre of each button. 0 is the left or upper edge of the window and 1 the other one, so
## that it also fits a window of another size.
var centers: Dictionary[StringName, Vector2] = {}
## The size of each button, as in TouchLayout.step_of().
var steps: Dictionary[StringName, int] = {}

var _path: String


func _init(path := GameLanguage.DEFAULT_PATH) -> void:
	_path = path


## Uses the layout of the last time. Values that are missing or wrong are left out.
func restore() -> void:
	var settings := ConfigFile.new()
	if settings.load(_path) != OK:
		return
	for button in TouchLayout.BUTTONS:
		var value: Variant = settings.get_value(SECTION, button, false)
		if value is Vector3 and (value as Vector3).is_finite():
			centers[button] = Vector2(value.x, value.y).clampf(0, 1)
			steps[button] = clampi(roundi((value.z - 1) * LAST_STEP), 0, LAST_STEP)


func store() -> void:
	var settings := ConfigFile.new()
	# Other settings in the file stay. There may be no file yet.
	settings.load(_path)
	for button in TouchLayout.BUTTONS:
		if button in centers:
			var center := centers[button]
			var factor := 1 + float(steps[button]) / LAST_STEP
			settings.set_value(SECTION, button, Vector3(center.x, center.y, factor))
		else:
			settings.set_value(SECTION, button, null)
	settings.save(_path)


## Goes back to the first layout.
func reset() -> void:
	centers.clear()
	steps.clear()
	store()
