extends MapTest
## The city Rookford and its arena.

const MAPS := "res://src/overworld/maps/"
const TORVA: TrainerData = preload("res://src/overworld/npcs/torva.tres")


func test_the_route_leads_to_the_city_and_the_arena() -> void:
	load_map(MAPS + "route_1.tscn")
	_assert_way_to(&"CityDoor", "rookford")
	assert_void_is_out_of_view(reachable_cells(_start()))
	load_map(MAPS + "rookford.tscn")
	_assert_way_to(&"RouteDoor", "route_1")
	_assert_way_to(&"ArenaDoor", "rookford_arena")
	assert_void_is_out_of_view(reachable_cells(_start()))
	load_map(MAPS + "rookford_arena.tscn")
	_assert_way_to(&"Exit", "rookford")


func test_everyone_can_be_talked_to() -> void:
	for file: String in ["rookford", "rookford_arena"]:
		load_map(MAPS + file + ".tscn")
		assert_everyone_can_be_talked_to(_start())


func test_the_city_does_not_look_like_the_home_town() -> void:
	var looks: Array[Dictionary] = []
	for file: String in ["home_town", "rookford"]:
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
		looks.append(look)
	for part: Variant in looks[1]:
		assert_false(part in looks[0], str(part))


func test_the_leader_waits_and_gives_the_badge() -> void:
	load_map(MAPS + "rookford_arena.tscn")
	var torva: Trainer = map.get_node("Torva")
	assert_eq(torva.data, TORVA)
	var free := func(_cell: Vector2i) -> bool: return false
	assert_false(torva.sees(torva.cell() + Vector2i.DOWN, map.progress, free))
	map.finish_battle(torva.challenge(), true)
	assert_true(torva.is_beaten(map.progress))
	assert_eq(map.inventory.count(&"rook_badge"), 1)


func test_a_trainer_in_the_arena_never_blocks_the_way() -> void:
	load_map(MAPS + "rookford_arena.tscn")
	var torva: Trainer = map.get_node("Torva")
	for trainer_name: String in ["Marten", "Selma"]:
		var trainer: Trainer = map.get_node(trainer_name)
		var home := trainer.position
		for distance in range(0, trainer.sight):
			trainer.position = home + Vector2(0, 16 * distance)
			var reached := reachable_cells(_start())
			assert_has(reached, torva.cell() + Vector2i.DOWN, "%s %d" % [trainer_name, distance])
		trainer.position = home


func test_the_trainers_get_stronger_up_to_the_leader() -> void:
	var last: TrainerData = load("res://src/overworld/npcs/juna.tres")
	for file: String in ["marten", "selma", "torva"]:
		var data: TrainerData = load("res://src/overworld/npcs/%s.tres" % file)
		assert_eq(data.later_step, data.challenge.win_step, file)
		var opponent := data.challenge.opponent
		var weaker := last.challenge.opponent
		assert_gte(opponent.depth, weaker.depth, file)
		assert_lt(opponent.mistake_chance, weaker.mistake_chance, file)
		assert_lt(opponent.carelessness, weaker.carelessness, file)
		assert_gt(data.challenge.reward.min_money, last.challenge.reward.min_money, file)
		assert_gt(data.challenge.reward.max_money, last.challenge.reward.max_money, file)
		last = data


func test_the_city_teaches_the_weakness_of_the_leader_for_both_colours() -> void:
	load_map(MAPS + "rookford.tscn")
	var teacher: Npc = map.get_node("OpeningTeacher")
	var taught: Array[ChessOpening] = []
	for choice in teacher.data.dialogue.choices:
		if choice.lesson:
			taught.append((choice.lesson as OpeningLesson).opening)
	var sides := {}
	for opening in TORVA.challenge.opponent.weaknesses:
		assert_has(taught, opening)
		sides[opening.side] = true
	assert_eq(sides.size(), 2)


func test_the_leader_walks_into_the_openings() -> void:
	var torva := TORVA.challenge.opponent
	for opening in torva.weaknesses:
		var game := ChessGame.new()
		var own_side := ChessPiece.opponent(opening.side)
		assert_false(torva.is_weakened(game, own_side))
		for text in opening.moves.split(" "):
			var move := ChessMove.from_uci(text)
			if game.board.turn == own_side:
				var answers := torva.opening_moves(game.board)
				assert_true(answers.any(move.equals), text)
			assert_true(game.play(move), text)
		assert_true(torva.is_weakened(game, own_side))


func _assert_way_to(door_name: StringName, target: String) -> void:
	var door: Door = map.get_node(NodePath(door_name))
	assert_eq(door.target_map, MAPS + target + ".tscn")
	assert_has(reachable_cells(_start()), door.cell(), door_name)


func _start() -> Vector2i:
	return Vector2i((map.get_node("Player") as Player).position) / GridWalker.TILE_SIZE
