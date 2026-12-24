extends MapTest
## The cities of the journey, their arenas and the routes between them.

const MAPS := "res://src/overworld/maps/"
const NPCS := "res://src/overworld/npcs/"
## Doors that connect the maps, in both directions.
const WAYS := [
	["home_town", "RouteDoor", "route_1", "TownDoor"],
	["home_town", "FriendHouseDoor", "friend_house", "Exit"],
	["route_1", "CityDoor", "rookford", "RouteDoor"],
	["route_1", "CaveDoor", "cave", "Exit"],
	["rookford", "ArenaDoor", "rookford_arena", "Exit"],
	["rookford", "Route2Door", "route_2", "CityDoor"],
	["route_2", "BayDoor", "bishops_bay", "RouteDoor"],
	["bishops_bay", "ShopDoor", "bishops_bay_shop", "Exit"],
	["bishops_bay", "ArenaDoor", "bishops_bay_arena", "Exit"],
	["bishops_bay", "Route3Door", "route_3", "BayDoor"],
	["route_3", "CityDoor", "knightholm", "RouteDoor"],
	["knightholm", "ArenaDoor", "knightholm_arena", "Exit"],
]
const CITIES: Array[String] = ["home_town", "rookford", "bishops_bay", "knightholm"]
## City, leader, badge.
const ARENAS := [
	["rookford", "torva", &"rook_badge"],
	["bishops_bay", "marisol", &"bishop_badge"],
	["knightholm", "solveig", &"knight_badge"],
]
## Everyone who plays on the journey, in the order in which the player meets them, by map.
const TRAINERS := {
	"route_1": ["tilda", "bruno", "juna", "pip_route_1"],
	"rookford_arena": ["marten", "selma", "torva"],
	"route_2": ["fenna", "ole", "kaja", "pip_route_2"],
	"bishops_bay_arena": ["pelle", "runa", "marisol"],
	"route_3": ["tomas", "linnea", "viggo", "pip_route_3"],
	"knightholm_arena": ["astrid", "birk", "solveig"],
}
const LEADERS: Array[String] = ["torva", "marisol", "solveig"]


func test_all_ways_are_open_in_both_directions() -> void:
	for way: Array in WAYS:
		_assert_way(way[0], way[1], way[2], way[3])
		_assert_way(way[2], way[3], way[0], way[1])


func test_the_void_is_never_in_view_outside() -> void:
	for file: String in ["route_1", "rookford", "route_2", "bishops_bay", "route_3", "knightholm"]:
		_load_open(file)
		assert_void_is_out_of_view(reachable_cells(_start()))


func test_everyone_can_be_talked_to() -> void:
	for way: Array in WAYS:
		_load_open(way[2])
		assert_everyone_can_be_talked_to(_start())


func test_badges_open_the_gates() -> void:
	for way: Array in [
		["rookford", "Route2Door", Vector2i.RIGHT, &"rook_badge"],
		["bishops_bay", "Route3Door", Vector2i.UP, &"bishop_badge"],
	]:
		load_map(MAPS + way[0] + ".tscn")
		var gate: Gate = map.get_node("Gate")
		var door: Door = map.get_node(way[1] as String)
		assert_eq(gate.interact(way[2], map.progress, map.inventory), gate.closed)
		assert_does_not_have(reachable_cells(_start()), door.cell())
		map.inventory.add(way[3])
		assert_eq(gate.interact(way[2], map.progress, map.inventory), gate.opened)
		assert_has(reachable_cells(_start()), door.cell())


## Buildings and tile sheets.
func test_no_city_looks_like_another() -> void:
	var seen := {}
	for file in CITIES:
		load_map(MAPS + file + ".tscn")
		var look := {}
		for child in map.get_children():
			if child is Building:
				assert_false((child as Building).texture in look, "every house has its own image")
				look[(child as Building).texture] = true
			var layer := child as TileMapLayer
			if layer:
				for cell in layer.get_used_cells():
					look[layer.get_cell_source_id(cell)] = true
		for part: Variant in look:
			assert_false(part in seen, "%s in %s" % [part, file])
		seen.merge(look)


func test_leaders_wait_and_give_their_badge() -> void:
	for arena: Array in ARENAS:
		load_map(MAPS + arena[0] + "_arena.tscn")
		var leader := _trainer(arena[1])
		var free := func(_cell: Vector2i) -> bool: return false
		assert_false(leader.sees(leader.cell() + Vector2i.DOWN, map.progress, free))
		map.finish_battle(leader.challenge(), true)
		assert_true(leader.is_beaten(map.progress))
		assert_eq(map.inventory.count(arena[2]), 1)


func test_trainers_never_block_the_way() -> void:
	for way: Array in WAYS:
		_load_open(way[2])
		var goals := _way_out_and_leader()
		for child in map.get_children():
			var trainer := child as Trainer
			if trainer == null:
				continue
			var home := trainer.position
			var step := Vector2(Player.SHEET_ROWS[trainer.start_facing] * GridWalker.TILE_SIZE)
			for distance in trainer.sight:
				trainer.position = home + step * distance
				var reached := reachable_cells(_start())
				for goal in goals:
					assert_true(goal in reached, "%s %d" % [trainer.name, distance])
			trainer.position = home


func test_every_trainer_is_on_the_right_map() -> void:
	for file: String in TRAINERS:
		load_map(MAPS + file + ".tscn")
		var found := map.get_children().filter(func(child: Node) -> bool: return child is Trainer)
		assert_eq(found.size(), (TRAINERS[file] as Array).size(), file)
		for trainer_file: String in TRAINERS[file]:
			assert_eq(_trainer(trainer_file).data, _data(trainer_file))


func test_the_opponents_get_stronger() -> void:
	var last_file := ""
	for files: Array in TRAINERS.values():
		for file: String in files:
			var data := _data(file)
			assert_eq(data.later_step, data.challenge.win_step, file)
			assert_eq(data.challenge.win_step, StringName("beat_" + file))
			assert_gt(data.challenge.opponent.weaknesses.size(), 0, file)
			# After a leader comes a new route, which starts a bit easier than the arena.
			if last_file and last_file not in LEADERS:
				_assert_stronger(data, _data(last_file), file)
			last_file = file
	_assert_stronger(_data("fenna"), _data("selma"), "fenna")
	_assert_stronger(_data("marisol"), _data("torva"), "marisol")
	_assert_stronger(_data("tomas"), _data("runa"), "tomas")
	_assert_stronger(_data("solveig"), _data("marisol"), "solveig")


func test_the_bay_shop_has_more_cosmetics() -> void:
	var counts: Array[int] = []
	for file: String in ["shopkeeper", "bay_shopkeeper"]:
		var data: NpcData = load(NPCS + file + ".tres")
		for choice in data.dialogue.choices:
			if choice.shop:
				var items := choice.shop.items(1)
				counts.append(
					items.filter(func(item: Item) -> bool: return item is Cosmetic).size()
				)
	assert_eq(counts.size(), 2)
	assert_gt(counts[1], counts[0])


func test_cities_teach_the_weaknesses_of_their_leader_for_both_colours() -> void:
	for arena: Array in ARENAS:
		load_map(MAPS + arena[0] + ".tscn")
		var teacher: Npc = map.get_node("OpeningTeacher")
		var taught: Array[ChessOpening] = []
		for choice in teacher.data.dialogue.choices:
			if choice.lesson:
				taught.append((choice.lesson as OpeningLesson).opening)
		var sides := {}
		for opening in _data(arena[1]).challenge.opponent.weaknesses:
			assert_has(taught, opening)
			sides[opening.side] = true
		assert_eq(sides.size(), 2, arena[1])


func test_leaders_walk_into_these_openings() -> void:
	for arena: Array in ARENAS:
		var leader := _data(arena[1]).challenge.opponent
		for opening in leader.weaknesses:
			var game := ChessGame.new()
			var own_side := ChessPiece.opponent(opening.side)
			assert_false(leader.is_weakened(game, own_side))
			for text in opening.moves.split(" "):
				var move := ChessMove.from_uci(text)
				if game.board.turn == own_side:
					var answers := leader.opening_moves(game.board)
					assert_true(answers.any(move.equals), text)
				assert_true(game.play(move), text)
			assert_true(leader.is_weakened(game, own_side), opening.title)


func test_the_friend_walks_from_every_route_to_the_next_city() -> void:
	for way: Array in [["route_1", "CityDoor"], ["route_2", "BayDoor"], ["route_3", "CityDoor"]]:
		load_map(MAPS + way[0] + ".tscn")
		map.progress.complete(Companion.RESCUED_STEP)
		var pip := _trainer("pip_" + way[0])
		var player: Player = map.get_node("Player")
		var side := Player.SHEET_ROWS[pip.start_facing]
		player.enter(pip.cell() + side, map.is_blocked, -side)
		map.finish_battle(pip.challenge(), true)
		var box: DialogueBox = map.get_node("DialogueBox")
		box.hide()
		box.finished.emit()
		assert_true(player.is_busy, way[0])
		assert_false(map._companion.visible, "makes room")
		simulate(pip, 200, 0.0)
		assert_false(pip.visible, way[0])
		assert_eq(pip.cell(), (map.get_node(way[1] as String) as Door).cell(), way[0])
		assert_false(player.is_busy, way[0])


## The coins depend on the area and not on the number of the battle.
func test_every_area_gives_more_coins_than_the_one_before() -> void:
	var otto: NpcData = load(NPCS + "otto.tres")
	var last := otto.dialogue.choices[0].reward
	for area: String in TRAINERS:
		var usual := _data(TRAINERS[area][0]).challenge.reward
		assert_gt(usual.min_money, last.min_money, area)
		assert_gt(usual.max_money, last.max_money, area)
		for file: String in TRAINERS[area]:
			var reward := _data(file).challenge.reward
			if file in LEADERS:
				assert_gt(reward.min_money, 2 * usual.max_money, file)
			else:
				assert_eq(reward, usual, file)
		last = usual


func _assert_way(from: String, door_name: String, to: String, back: String) -> void:
	_load_open(from)
	var door: Door = map.get_node(door_name)
	assert_eq(door.target_map, MAPS + to + ".tscn")
	assert_eq(door.target_door, StringName(back))
	assert_has(reachable_cells(_start()), door.cell(), "%s in %s" % [door_name, from])


func _assert_stronger(data: TrainerData, weaker: TrainerData, label: String) -> void:
	var opponent := data.challenge.opponent
	assert_gte(opponent.depth, weaker.challenge.opponent.depth, label)
	assert_lte(opponent.mistake_chance, weaker.challenge.opponent.mistake_chance, label)
	assert_lt(opponent.carelessness, weaker.challenge.opponent.carelessness, label)


## All gates and doors of the map are open.
func _load_open(file: String) -> void:
	load_map(MAPS + file + ".tscn")
	for child in map.get_children():
		if child is Gate:
			map.progress.complete((child as Gate).open_step)
		elif child is Door and (child as Door).open_step:
			map.progress.complete((child as Door).open_step)


## Cells the player has to reach: the doors and the place in front of the leader.
func _way_out_and_leader() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for child in map.get_children():
		if child is Door and not (child as Door).is_locked(map.progress):
			cells.append((child as Door).cell())
		if child is Trainer and (child as Trainer).sight == 0:
			cells.append((child as Trainer).cell() + Vector2i.DOWN)
	return cells


func _data(file: String) -> TrainerData:
	return load(NPCS + file + ".tres")


func _trainer(file: String) -> Trainer:
	return map.get_node(file.to_pascal_case())


func _start() -> Vector2i:
	return Vector2i((map.get_node("Player") as Player).position) / GridWalker.TILE_SIZE
