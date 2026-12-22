extends GutTest


func test_font_is_not_smoothed() -> void:
	var font: FontFile = load("res://assets/fonts/press_start_2p.ttf")
	assert_eq(font.antialiasing, TextServer.FONT_ANTIALIASING_NONE)
	assert_eq(font.hinting, TextServer.HINTING_NONE)
	assert_eq(font.subpixel_positioning, TextServer.SUBPIXEL_POSITIONING_DISABLED)
