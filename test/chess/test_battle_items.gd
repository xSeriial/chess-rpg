extends BattleTest
## Items used in a game, played with real button presses.

const MATE_IN_ONE := "7k/8/6K1/8/8/8/8/R7 w - - 0 1"

var _bag: BattleBag


func test_the_menu_offers_items_and_giving_up() -> void:
	_start()
	_open_menu()
	assert_eq(_labels(_choices()), "ITEMS\nLOOK BACK\nGIVE UP\nBACK")
	for i in 3:
		_press(&"pad_down")
	_press(&"button_a")
	assert_false(_box.visible)
	_press_on("e2")
	assert_eq(_view.targets, _squares("e3 e4"), "the game goes on")


func test_only_battle_items_are_shown_and_b_goes_back() -> void:
	_start_with([&"scout_letter", &"hint", &"clothes_scarf"])
	_open_items()
	assert_eq(_labels(_bag.get_node("List")), "HINT".rpad(25) + "x1")
	_press(&"button_b")
	assert_false(_bag.visible)
	assert_eq(_status(), "YOUR TURN")
	_press_on("e2")
	assert_eq(_view.targets, _squares("e3 e4"))


func test_without_items_the_list_is_empty() -> void:
	_start()
	_open_items()
	_press(&"button_a")
	assert_true(_bag.visible)
	assert_eq((_bag.get_node("Description/Text") as Label).text, _bag.empty_text)


func test_drawback_takes_back_the_last_move_and_the_answer() -> void:
	_start_with([&"drawback"])
	_play("e2", "e4")
	var after_one := _battle.game.board
	var answer := _view.highlights
	_play("a2", "a3")
	_use_first()
	assert_string_contains(_text(), "take back")
	_close_text()
	assert_true(after_one.is_same_position(_battle.game.board))
	assert_eq(_view.board, _battle.game.board)
	assert_eq(_view.highlights, answer, "the last move is marked again")
	assert_eq(_battle.inventory.count(&"drawback"), 0)
	_play("d2", "d4")
	assert_eq(_battle.game.move_count(), 4, "the game goes on")


func test_drawback_is_kept_without_a_move_of_the_player() -> void:
	_start_as_black()
	_battle.inventory.add(&"drawback")
	_let_the_opponent_answer()
	_use_first()
	assert_eq(_said(), _item(&"drawback").useless.pages[0])
	_close_text()
	assert_eq(_battle.game.move_count(), 1)
	assert_eq(_battle.inventory.count(&"drawback"), 1)


func test_hint_shows_the_best_move_until_the_player_moves() -> void:
	_start_with([&"hint", &"hint"], MATE_IN_ONE)
	_use_first()
	assert_eq(_status(), "THINKING")
	_press(&"button_a")
	assert_eq(_view.targets, NONE, "no moves while it looks for the hint")
	_let_the_opponent_answer()
	assert_eq(_status(), "YOUR TURN\nBEST MOVE")
	assert_eq(_view.highlights, _squares("a1 a8"))
	assert_eq(_battle.game.move_count(), 0, "the player has to make the move")
	assert_eq(_battle.inventory.count(&"hint"), 1)
	_use_first()
	assert_eq(_said(), _item(&"hint").useless.pages[0])
	_close_text()
	assert_eq(_battle.inventory.count(&"hint"), 1)
	assert_eq(_view.highlights, _squares("a1 a8"), "still shown")
	_play("a1", "b1")
	assert_eq(_status(), "YOUR TURN")


func test_a_hint_in_check_still_shows_the_check() -> void:
	_start_with([&"hint"], "4k3/8/8/8/8/8/8/K3r3 w - - 0 1")
	_use_first()
	_let_the_opponent_answer()
	assert_eq(_status(), "CHECK!\nBEST MOVE")


func test_spyglass_shows_the_plan_of_the_opponent() -> void:
	_start_with([&"spyglass"], "6k1/r4ppp/8/8/8/8/6PP/7K w - - 0 1")
	_use_first()
	_let_the_opponent_answer()
	assert_eq(_view.highlights, _squares("a7 a1"), "mate on the first rank")
	assert_eq(_status(), "YOUR TURN\nTHREAT")
	assert_eq(_battle.game.board.turn, ChessPiece.Side.WHITE)
	assert_eq(_battle.inventory.count(&"spyglass"), 0)


func test_spyglass_is_kept_in_check() -> void:
	_start_with([&"spyglass"], "4k3/8/8/8/8/8/8/K3r3 w - - 0 1")
	_use_first()
	assert_eq(_said(), _item(&"spyglass").useless.pages[0])
	assert_eq(_battle.inventory.count(&"spyglass"), 1)


func test_goggles_show_who_holds_the_squares_until_the_player_moves() -> void:
	_start_with([&"xray_goggles", &"xray_goggles"])
	assert_false(_view.has_xray)
	_use_first()
	assert_string_contains(_said(), "Green squares are yours")
	_close_text()
	assert_true(_view.has_xray)
	assert_eq(_view.reach_of(ChessMove.square("f3")), Vector2i(4, 0))
	assert_eq(_view.reach_of(ChessMove.square("d7")), Vector2i(0, 4))
	_use_first()
	assert_eq(_said(), _item(&"xray_goggles").useless.pages[0])
	_close_text()
	assert_eq(_battle.inventory.count(&"xray_goggles"), 1)
	_press_on("e2")
	_press_on("e4")
	assert_false(_view.has_xray)


func test_goggles_count_for_the_side_of_the_player() -> void:
	_start_as_black("4k3/8/8/8/8/8/8/R3K3 b - - 0 1")
	_battle.inventory.add(&"xray_goggles")
	_use_first()
	_close_text()
	assert_true(_view.is_coloured(ChessMove.square("a8")))
	assert_eq(_view.reach_of(ChessMove.square("a8")), Vector2i(0, 1))
	assert_eq(_view.reach_of(ChessMove.square("e7")), Vector2i(1, 0))


func test_goggles_keep_the_hint() -> void:
	_start_with([&"hint", &"xray_goggles"], MATE_IN_ONE)
	_use_first()
	var end := Time.get_ticks_msec() + 5000
	while _view.highlights.is_empty() and Time.get_ticks_msec() < end:
		simulate(_battle, 1, 0.0, true)
	var hint := _view.highlights
	assert_eq(hint.size(), 2)
	_use_first()
	_close_text()
	assert_true(_view.has_xray)
	assert_eq(_view.highlights, hint)
	for square in hint:
		assert_false(_view.is_coloured(square), "the marker of the hint is visible")
	assert_true(_view.is_coloured(ChessMove.square("a2")))


func test_goggles_also_work_while_looking_back() -> void:
	_start_with([&"xray_goggles"])
	_play("e2", "e4")
	_use_first()
	_close_text()
	assert_eq(_view.reach_of(ChessMove.square("d5")).x, 1, "the pawn on e4")
	for i in 2:
		_press(&"button_l")
	assert_eq(_status(), "MOVE\n0/2")
	assert_true(_view.has_xray)
	assert_eq(_view.reach_of(ChessMove.square("d5")).x, 0, "the pawn was still on e2")
	_press(&"button_b")
	assert_true(_view.is_coloured(ChessMove.square("e2")))


func test_cheese_distracts_for_one_move() -> void:
	_start_with([&"smelly_cheese", &"smelly_cheese"])
	_use_first()
	_close_text()
	assert_true(_battle._is_opponent_distracted)
	_use_first()
	assert_eq(_said(), _item(&"smelly_cheese").useless.pages[0])
	_close_text()
	assert_eq(_battle.inventory.count(&"smelly_cheese"), 1)
	_play("e2", "e4")
	assert_false(_battle._is_opponent_distracted)
	assert_eq(_battle.game.move_count(), 2)


func test_cheese_is_kept_against_someone_who_never_looks_ahead() -> void:
	_start_game(ChessGame.new(), load("res://src/chess/opponents/friend.tres"))
	_battle.inventory.add(&"smelly_cheese")
	_use_first()
	assert_eq(_said(), _item(&"smelly_cheese").useless.pages[0])
	assert_eq(_battle.inventory.count(&"smelly_cheese"), 1)


func test_a_distracted_opponent_does_not_see_the_answer() -> void:
	# The pawn on d5 is protected.
	var game := ChessGame.new(ChessBoard.from_fen("3qk3/8/8/3P4/4P3/8/8/4K3 b - - 0 1"))
	var master: ChessOpponent = load("res://src/chess/opponents/master.tres")
	var distracted := master.distracted()
	assert_eq(distracted.mistake_chance_in(distracted.min_thinking_msec), 100)
	var captures := 0
	for i in 20:
		var engine := ChessEngine.new()
		engine.random.seed = i
		if engine.find_move(game, distracted, 500).to_uci() == "d8d5":
			captures += 1
	assert_gt(captures, 10)
	assert_eq(master.distracted().opening_moves(ChessBoard.from_fen()).size(), 0)


func test_lucky_coin_doubles_the_coins_once() -> void:
	_start_with([&"lucky_coin", &"lucky_coin"])
	assert_eq(_battle.money_factor, 1)
	_use_first()
	_close_text()
	assert_eq(_battle.money_factor, 2)
	_use_first()
	assert_eq(_said(), _item(&"lucky_coin").useless.pages[0])
	assert_eq(_battle.inventory.count(&"lucky_coin"), 1)


func test_every_battle_item_is_complete_and_for_sale() -> void:
	var stock: ShopStock = load("res://src/shop/pawnfield.tres")
	var effects := {}
	for file in ResourceLoader.list_directory(Item.DIR):
		var item := Item.find(file.get_basename()) as BattleItem
		if item == null:
			continue
		effects[item.effect] = true
		assert_has(stock.always, item)
		assert_not_null(item.useless, item.name)
		assert_true(item.used != null or item.status != "", item.name)
		assert_lte(item.status.length(), 9, item.name)
	assert_eq(effects.size(), BattleItem.Effect.size())


func _start_with(items: Array[StringName], fen: String = ChessBoard.START_FEN) -> void:
	_start(fen)
	for item in items:
		_battle.inventory.add(item)


func _open_menu() -> void:
	_press(&"button_start")
	for i in 5:
		if not _choices().visible:
			_press(&"button_a")
	assert_true(_choices().visible)


func _open_items() -> void:
	_open_menu()
	_press(&"button_a")
	_bag = _battle.get_node("BattleBag")
	assert_true(_bag.visible)
	assert_false(_box.visible)


func _use_first() -> void:
	_open_items()
	_press(&"button_a")
	assert_false(_bag.visible)


func _close_text() -> void:
	for i in 10:
		if _box.visible:
			_press(&"button_a")
	assert_false(_box.visible)


## The whole text of the open dialogue on one line.
func _said() -> String:
	assert_true(_box.visible)
	return " ".join(_box._pages).replace("\n", " ")


func _choices() -> ChoiceList:
	return _box.get_node("Choices")


func _labels(list: ChoiceList) -> String:
	return (list.get_node("Labels") as Label).text


func _item(id: StringName) -> BattleItem:
	return Item.find(id) as BattleItem
