extends GutTest


func test_short_text_is_one_page() -> void:
	assert_eq(TextPager.paginate(["Hello!"]), ["Hello!"] as Array[String])


func test_every_text_starts_on_a_new_page() -> void:
	assert_eq(TextPager.paginate(["One", "Two"]), ["One", "Two"] as Array[String])


func test_wraps_at_words_and_continues_on_the_next_page() -> void:
	var text := "The knight jumps over other pieces and always lands on the other colour."
	var expected: Array[String] = [
		"The knight jumps over\nother pieces and always",
		"lands on the other colour.",
	]
	assert_eq(TextPager.paginate([text]), expected)


func test_a_line_can_be_filled_completely() -> void:
	var line := "a".repeat(20) + " " + "b".repeat(5)
	assert_eq(TextPager.wrap_lines(line), [line] as Array[String])
	assert_eq(TextPager.wrap_lines(line + "b c"), ["a".repeat(20), "bbbbbb c"] as Array[String])


func test_cuts_words_that_are_longer_than_a_line() -> void:
	var lines := TextPager.wrap_lines("a " + "x".repeat(60))
	assert_eq(lines, ["a", "x".repeat(26), "x".repeat(26), "x".repeat(8)] as Array[String])


func test_keeps_line_breaks() -> void:
	assert_eq(TextPager.wrap_lines("Yes.\nNo."), ["Yes.", "No."] as Array[String])


func test_a_trailing_line_break_adds_no_blank_page() -> void:
	assert_eq(TextPager.paginate(["One\nTwo\n"]), ["One\nTwo"] as Array[String])
