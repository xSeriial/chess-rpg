extends GutTest


func test_quick_moves_are_mistakes_more_often() -> void:
	var opponent := _opponent(20)
	assert_eq(opponent.mistake_chance_in(1000), 40)
	assert_eq(opponent.mistake_chance_in(2000), 20)
	assert_eq(opponent.mistake_chance_in(3000), 0)


func test_the_mistake_chance_stays_below_100_percent() -> void:
	assert_eq(_opponent(80).mistake_chance_in(1000), 100)


func test_a_fixed_time_does_not_change_the_mistake_chance() -> void:
	var opponent := _opponent(20)
	opponent.max_thinking_msec = opponent.min_thinking_msec
	assert_eq(opponent.mistake_chance_in(1000), 20)


func _opponent(mistake_chance: int) -> ChessOpponent:
	var opponent := ChessOpponent.new()
	opponent.mistake_chance = mistake_chance
	opponent.min_thinking_msec = 1000
	opponent.max_thinking_msec = 3000
	return opponent
