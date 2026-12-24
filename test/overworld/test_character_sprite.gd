extends GutTest


func test_idle_frames_play_after_the_standing_frame_and_repeat() -> void:
	var columns: Array[int] = []
	for step in 7:
		columns.append(CharacterSprite.idle_column(step * CharacterSprite.IDLE_FRAME_TICKS, 5))
	assert_eq(columns, [0, 3, 4, 0, 3, 4, 0] as Array[int])


func test_every_frame_lasts_the_same_time() -> void:
	assert_eq(CharacterSprite.idle_column(CharacterSprite.IDLE_FRAME_TICKS - 1, 5), 0)
	assert_eq(CharacterSprite.idle_column(CharacterSprite.IDLE_FRAME_TICKS * 2 - 1, 5), 3)


func test_a_sheet_without_idle_frames_stands_still() -> void:
	var sprite := CharacterSprite.new()
	sprite.texture = _sheet(5)
	sprite.vframes = 4
	add_child_autofree(sprite)
	for tick in 40:
		sprite.idle()
	assert_eq(sprite.frame_coords.x, 4)
	sprite.set_sheet(_sheet(3))
	assert_eq(sprite.hframes, 3)
	for tick in 100:
		sprite.idle()
		assert_eq(sprite.frame_coords.x, 0)


func test_a_smaller_sheet_stands_during_missing_frames() -> void:
	var sprites: Array[CharacterSprite] = []
	for columns: int in [5, 3]:
		var sprite := CharacterSprite.new()
		sprite.texture = _sheet(columns)
		sprite.vframes = 4
		add_child_autofree(sprite)
		sprites.append(sprite)
	sprites[0].frame_coords = Vector2i(4, 2)
	sprites[1].copy_frame(sprites[0])
	assert_eq(sprites[1].frame_coords, Vector2i(0, 2))


func _sheet(columns: int) -> Texture2D:
	return ImageTexture.create_from_image(
		Image.create_empty(columns * 16, 128, false, Image.FORMAT_RGBA8)
	)
