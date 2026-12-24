extends GutTest

const PACK := &"surprise_pack"

var _inventory: Inventory
var _pack: SurprisePack = Item.find(PACK)
var _random := RandomNumberGenerator.new()


func before_each() -> void:
	_inventory = Inventory.new()
	_inventory.add(PACK)


func test_gives_a_new_cosmetic_for_the_pack() -> void:
	var pages := _pack.open(_inventory, _random)
	var items := _inventory.items()
	assert_eq(items.size(), 1, "the pack is gone")
	assert_true(items[0] is Cosmetic)
	assert_eq(pages, ["You got the %s!" % items[0].name] as Array[String])


func test_is_kept_when_there_is_nothing_new() -> void:
	for cosmetic in Cosmetic.all():
		_inventory.add(cosmetic.id())
	assert_eq(_pack.open(_inventory, _random).size(), 0)
	assert_eq(_inventory.count(PACK), 1)


func test_there_are_never_more_packs_than_new_cosmetics() -> void:
	var cosmetics := Cosmetic.all()
	for cosmetic: Cosmetic in cosmetics.slice(2):
		_inventory.add(cosmetic.id())
	assert_true(_pack.is_wanted(_inventory))
	_inventory.add(PACK)
	assert_false(_pack.is_wanted(_inventory))
