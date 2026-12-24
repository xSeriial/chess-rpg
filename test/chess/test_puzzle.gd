extends LessonTest
## Puzzles on the board, played with real button presses, and the puzzles on the maps.

const PUZZLES_DIR := "res://src/chess/puzzles/"
const MAPS_DIR := "res://src/overworld/maps/"
const STEP := &"beat_pip"


func test_the_player_solves_a_puzzle() -> void:
	_start_lesson(PUZZLES_DIR + "chess_club")
	assert_string_contains(" ".join(_box._pages).replace("\n", " "), "Checkmate in 2 moves")
	_close_text()
	assert_eq(_lesson_status(), "YOUR TURN")
	_play_uci("f3c6")
	_let_the_teacher_move()
	assert_eq(_view.board.kind_at(ChessMove.square("b7")), ChessPiece.Kind.NONE, "the answer")
	_play_uci("e2a6")
	assert_string_contains(_page(0), "Solved")
	assert_eq(_box._pages.size(), TextPager.paginate(_lesson.done.pages).size(), "no empty tip")
	_close_text()
	assert_signal_emitted_with_parameters(_lesson, "finished", [true])


func test_a_wrong_move_gives_no_hint() -> void:
	_start_lesson(PUZZLES_DIR + "chess_club")
	_close_text()
	_press_on("g1")
	_press_on("h1")
	assert_true(_box.visible)
	assert_true(_lesson.lesson.example().start().board.is_same_position(_view.board))
	assert_eq(_view.highlights, NONE)
	assert_eq(_view.cursor, ChessMove.square("h1"))
	_close_text()
	_play_uci("f3c6")
	assert_eq(_view.board.kind_at(ChessMove.square("c6")), ChessPiece.Kind.QUEEN, "try again")


func test_leaving_does_not_solve_the_puzzle() -> void:
	_start_lesson(PUZZLES_DIR + "classroom")
	_close_text()
	_press(&"button_start")
	_read_until_the_choice()
	_press(&"pad_down")
	_press(&"button_a")
	assert_signal_emitted_with_parameters(_lesson, "finished", [false])


func test_every_puzzle_is_correct() -> void:
	for file in DirAccess.get_files_at(PUZZLES_DIR):
		var challenge: PuzzleChallenge = load(PUZZLES_DIR + file)
		var puzzle := challenge.puzzle
		var game := puzzle.start()
		var solution := puzzle.solution()
		assert_ne(challenge.task, "", file)
		assert_eq(solution.size() % 2, 1, file + " ends with a move of the player")
		for move in solution:
			assert_true(game.play(move), file + ": " + move.to_uci())
		if "Checkmate" not in challenge.task:
			assert_eq(game.result, ChessGame.Result.ONGOING, file)
			continue
		var count := (solution.size() + 1) / 2
		assert_string_contains(challenge.task, "in %d move" % count)
		assert_eq(game.result, ChessGame.Result.CHECKMATE, file)
		assert_eq(_mates(puzzle.start().board, count), [solution[0].to_uci()], file)


func test_every_puzzle_is_on_a_map_and_can_be_reached() -> void:
	var placed: Array[LessonPlan] = []
	var rewards: Dictionary[int, Reward] = {}
	for map_file: String in ["home_town", "classroom", "chess_club", "cave"]:
		var map: OverworldMap = load(MAPS_DIR + map_file + ".tscn").instantiate()
		add_child_autofree(map)
		map.progress.complete(STEP)
		for child in map.get_children():
			var board := child as Sign
			if board == null or board.dialogue.choices.is_empty():
				continue
			var choice := board.dialogue.choices[0]
			if choice.lesson == null:
				continue
			placed.append(choice.lesson)
			assert_ne(choice.win_step, &"")
			assert_false((board.get_node("SolvedMark") as Sprite2D).visible, "not solved yet")
			var moves := ((choice.lesson as PuzzleChallenge).puzzle.solution().size() + 1) / 2
			if moves not in rewards:
				rewards[moves] = choice.reward
			assert_eq(choice.reward, rewards[moves], "the same for equal puzzles")
			assert_eq(board.interact(Vector2i.UP, map.progress, map.inventory), board.dialogue)
			map.progress.complete(choice.win_step)
			assert_eq(
				board.interact(Vector2i.UP, map.progress, map.inventory), board.later_dialogue
			)
			assert_true((board.get_node("SolvedMark") as Sprite2D).visible, "solved")
			var is_free := func(side: Vector2i) -> bool:
				return not map.is_blocked(board.cell() + side)
			assert_true(Player.SHEET_ROWS.any(is_free), board.name)
	var lengths := rewards.keys()
	lengths.sort()
	var last_money := 0
	for moves: int in lengths:
		assert_gt(rewards[moves].min_money, last_money, "harder puzzles give more")
		last_money = rewards[moves].max_money
	for file in DirAccess.get_files_at(PUZZLES_DIR):
		assert_eq(placed.count(load(PUZZLES_DIR + file)), 1, file)


func test_a_solved_puzzle_is_still_marked_on_the_next_visit() -> void:
	var map: OverworldMap = load(MAPS_DIR + "home_town.tscn").instantiate()
	map.progress.complete(&"solved_town_pond")
	add_child_autofree(map)
	assert_true((map.get_node("PondPuzzle/SolvedMark") as Sprite2D).visible)
	assert_false((map.get_node("SchoolPuzzle/SolvedMark") as Sprite2D).visible)


func test_the_town_has_no_puzzles_before_the_first_win() -> void:
	var map: OverworldMap = load(MAPS_DIR + "home_town.tscn").instantiate()
	add_child_autofree(map)
	var board: Sign = map.get_node("PondPuzzle")
	assert_false(board.visible)
	assert_false(map.is_blocked(board.cell()))
	map.progress.complete(STEP)
	assert_true(board.visible)
	assert_true(map.is_blocked(board.cell()))


## The first moves that force checkmate in this many moves.
func _mates(board: ChessBoard, count: int) -> Array[String]:
	var firsts: Array[String] = []
	for move in board.legal_moves():
		if _is_lost(board.after(move), count - 1):
			firsts.append(move.to_uci())
	return firsts


func _is_lost(board: ChessBoard, count: int) -> bool:
	var moves := board.legal_moves()
	if moves.is_empty():
		return board.is_check()
	return (
		count > 0
		and moves.all(
			func(move: ChessMove) -> bool: return not _mates(board.after(move), count).is_empty()
		)
	)
