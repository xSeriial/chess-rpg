class_name SurprisePack
extends Item
## An item that the player opens in the bag to get what is inside.

@export var contents: Reward


## The player never needs more packs than there are new cosmetics.
func is_wanted(inventory: Inventory) -> bool:
	return inventory.count(id()) < Cosmetic.missing(inventory).size()


## Swaps the pack for its contents. Returns the pages that tell the player about them. Without
## anything new inside there are none, and the pack is kept.
func open(inventory: Inventory, random: RandomNumberGenerator) -> Array[String]:
	var pages := contents.give(inventory, random)
	if pages:
		inventory.add(id(), -1)
	return pages
