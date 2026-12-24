extends GutTest

const SIZES := {
	Cosmetic.Kind.PIECES: Vector2(96, 32),
	Cosmetic.Kind.BOARD: Vector2(32, 16),
	Cosmetic.Kind.CLOTHES: Vector2(80, 128),
}

var _inventory: Inventory
var _random := RandomNumberGenerator.new()


func before_each() -> void:
	_inventory = Inventory.new()
	_random.seed = 1


func test_every_cosmetic_is_complete() -> void:
	for cosmetic in Cosmetic.all():
		var id := cosmetic.id()
		assert_not_null(cosmetic.picture, id)
		assert_eq(cosmetic.picture.get_size(), SIZES[cosmetic.kind], id)
		assert_eq(TextPager.wrap_lines(cosmetic.description).size(), 1, id)


func test_every_kind_comes_in_every_rarity() -> void:
	var titles := Cosmetic.all().map(func(item: Cosmetic) -> String: return item.title())
	for kind: String in ["PIECES", "BOARD", "CLOTHES"]:
		for rarity: String in ["COMMON", "RARE", "EPIC", "LEGENDARY"]:
			assert_has(titles, rarity + " " + kind)


func test_no_cosmetic_comes_twice_until_there_is_none_left() -> void:
	var count := Cosmetic.all().size()
	for i in count:
		var cosmetic := Cosmetic.pick_new(_inventory, _random)
		assert_eq(_inventory.count(cosmetic.id()), 0)
		_inventory.add(cosmetic.id())
	assert_null(Cosmetic.pick_new(_inventory, _random))


func test_higher_rarities_are_rarer() -> void:
	var counts: Array[int] = [0, 0, 0, 0]
	for i in 1000:
		counts[Cosmetic.pick_new(_inventory, _random).rarity] += 1
	for rarity in range(1, 4):
		assert_lt(counts[rarity], counts[rarity - 1])
	assert_gt(counts[3], 0)


func test_uses_one_of_each_kind() -> void:
	var marble: Cosmetic = Item.find(&"pieces_marble")
	var golden: Cosmetic = Item.find(&"pieces_golden")
	var cap: Cosmetic = Item.find(&"clothes_red_cap")
	for cosmetic: Cosmetic in [marble, cap, golden]:
		_inventory.toggle(cosmetic)
	assert_eq(_inventory.used(Cosmetic.Kind.PIECES), golden)
	assert_eq(_inventory.used(Cosmetic.Kind.CLOTHES), cap)
	assert_null(_inventory.used(Cosmetic.Kind.BOARD))
	_inventory.toggle(golden)
	assert_null(_inventory.used(Cosmetic.Kind.PIECES), "the normal look")


func test_the_look_survives_json() -> void:
	var cap: Cosmetic = Item.find(&"clothes_red_cap")
	_inventory.add(cap.id())
	_inventory.toggle(cap)
	var data: Dictionary = JSON.parse_string(JSON.stringify(_inventory.to_data()))
	assert_eq(Inventory.from_data(data).used(Cosmetic.Kind.CLOTHES), cap)


func test_wrong_looks_are_left_out() -> void:
	for used: Variant in ["clothes_red_cap", [3], ["gone"], ["scout_letter"], ["clothes_red_cap"]]:
		var data := {"items": {"scout_letter": 1}, "used": used}
		var inventory := Inventory.from_data(data)
		for kind: Cosmetic.Kind in Cosmetic.Kind.values():
			assert_null(inventory.used(kind), str(used))


func test_the_board_shows_the_look() -> void:
	var view := BoardView.new()
	autofree(view)
	var classic: Texture2D = load("res://assets/boards/classic.png")
	view.squares = classic
	view.dress(_inventory)
	assert_eq(view.squares, classic)
	var board: Cosmetic = Item.find(&"board_ocean")
	var pieces: Cosmetic = Item.find(&"pieces_forest")
	_inventory.toggle(board)
	_inventory.toggle(pieces)
	view.dress(_inventory)
	assert_eq(view.squares, board.picture)
	assert_eq(view.pieces, pieces.picture)
