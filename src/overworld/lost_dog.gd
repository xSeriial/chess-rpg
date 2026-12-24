class_name LostDog
extends Npc
## A dog that waits until the player finds it. Afterwards it follows as a Companion.


func is_present(progress: StoryProgress) -> bool:
	return super(progress) and not progress.is_complete(Companion.RESCUED_STEP)


func interact(player_facing: Vector2i, progress: StoryProgress, inventory: Inventory) -> Dialogue:
	var dialogue := super(player_facing, progress, inventory)
	progress.complete(Companion.RESCUED_STEP)
	return dialogue
