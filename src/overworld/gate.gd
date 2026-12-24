class_name Gate
extends Interactable
## Blocks the way until the player opens it with an item. The item is kept.

## Without a key, something else completes the step and opens the gate.
@export var key: Item
## The step of the story that is complete as soon as the gate is open.
@export var open_step: StringName
@export var closed: Dialogue
@export var opened: Dialogue


func is_present(progress: StoryProgress) -> bool:
	return super(progress) and not progress.is_complete(open_step)


func interact(_player_facing: Vector2i, progress: StoryProgress, inventory: Inventory) -> Dialogue:
	if key == null or inventory.count(key.id()) == 0:
		return closed
	progress.complete(open_step)
	return opened
