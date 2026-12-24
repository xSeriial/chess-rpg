class_name Npc
extends Interactable
## A person on a map. Turns towards the player to talk.

## The walk is over.
signal arrived

@export var data: NpcData
## In the order of Player.SHEET_ROWS.
@export_enum("Down", "Up", "Left", "Right") var start_facing := 0
## Leaves the map for good when this step of the story is complete. Stays if it is empty.
@export var leave_step: StringName
## Name of the door to walk to before leaving.
@export var leave_door: StringName

## True as long as the step to leave was not complete while the NPC was on the map.
var _is_staying := false
var _way: Array[Vector2i] = []
var _walker: GridWalker

@onready var _sprite: CharacterSprite = $Sprite


func _ready() -> void:
	_sprite.set_sheet(data.image)
	_sprite.face(Player.SHEET_ROWS[start_facing])


func _physics_process(_delta: float) -> void:
	if _walker == null:
		_sprite.idle()
		return
	if _walker.is_on_tile():
		if _way.is_empty():
			_walker = null
			_sprite.walk(0)
			arrived.emit()
			return
		_walker.facing = _way.pop_front() - _walker.cell
		_sprite.face(_walker.facing)
	_walker.tick(_walker.facing, false)
	_sprite.walk(_walker.stride())
	position = _walker.pixel_position()


## Walks from cell to cell and emits arrived at the end.
func walk(way: Array[Vector2i]) -> void:
	_way = way
	_walker = GridWalker.new(cell(), func(_cell: Vector2i) -> bool: return false)


## Whoever has to leave is still there until leave() is called, to say goodbye.
func is_present(progress: StoryProgress) -> bool:
	return super(progress) and (_is_staying or not _has_to_leave(progress))


func show_progress(progress: StoryProgress) -> void:
	if not _has_to_leave(progress):
		_is_staying = true
	super(progress)


func wants_to_leave(progress: StoryProgress) -> bool:
	return visible and _has_to_leave(progress)


func leave() -> void:
	_is_staying = false
	hide()


func interact(player_facing: Vector2i, progress: StoryProgress, inventory: Inventory) -> Dialogue:
	_sprite.face(-player_facing)
	if _has_gift(progress, inventory):
		inventory.add(data.gift.id())
		return data.gift_dialogue
	if data.last_dialogue and progress.is_complete(data.last_step):
		return data.last_dialogue
	if data.later_dialogue and progress.is_complete(data.later_step):
		return data.later_dialogue
	return data.dialogue


func _has_gift(progress: StoryProgress, inventory: Inventory) -> bool:
	if data.gift == null or inventory.count(data.gift.id()) > 0:
		return false
	return progress.is_complete(data.gift_step)


func _has_to_leave(progress: StoryProgress) -> bool:
	return not leave_step.is_empty() and progress.is_complete(leave_step)
