class_name Cosmetic
extends Item
## An item that only changes the look. The player owns each one at most once.

enum Kind { PIECES, BOARD, CLOTHES }
enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

## How often a random cosmetic has each rarity, compared to the others.
const RARITY_WEIGHTS: Dictionary[Rarity, float] = {
	Rarity.COMMON: 60.0,
	Rarity.RARE: 27.0,
	Rarity.EPIC: 10.0,
	Rarity.LEGENDARY: 3.0,
}

@export var kind := Kind.PIECES
@export var rarity := Rarity.COMMON
## Laid out like the other pictures of its kind, see assets/README.md.
@export var picture: Texture2D


## Translated, e.g. "RARE PIECES".
func type_text() -> String:
	return tr("%s %s" % [Rarity.find_key(rarity), Kind.find_key(kind)])


func is_wanted(inventory: Inventory) -> bool:
	return inventory.count(id()) == 0


## Always in the same order.
static func all() -> Array[Cosmetic]:
	var cosmetics: Array[Cosmetic] = []
	var files := ResourceLoader.list_directory(DIR)
	files.sort()
	for file in files:
		var cosmetic := find(file.get_basename()) as Cosmetic
		if cosmetic:
			cosmetics.append(cosmetic)
	return cosmetics


## Those the player does not own.
static func missing(inventory: Inventory) -> Array[Cosmetic]:
	return all().filter(func(cosmetic: Cosmetic) -> bool: return cosmetic.is_wanted(inventory))


## A random one that the player does not own. Null if there is none left.
static func pick_new(inventory: Inventory, random: RandomNumberGenerator) -> Cosmetic:
	var by_rarity: Dictionary[Rarity, Array] = {}
	for cosmetic in missing(inventory):
		by_rarity.get_or_add(cosmetic.rarity, []).append(cosmetic)
	if by_rarity.is_empty():
		return null
	var rarities := by_rarity.keys()
	var weights := rarities.map(func(key: Rarity) -> float: return RARITY_WEIGHTS[key])
	var candidates: Array = by_rarity[rarities[random.rand_weighted(weights)]]
	return candidates[random.randi() % candidates.size()]
