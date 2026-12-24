extends GutTest


func test_remembers_completed_steps() -> void:
	var progress := StoryProgress.new()
	assert_false(progress.is_complete(&"beat_pip"))
	progress.complete(&"beat_pip")
	progress.complete(&"beat_pip")
	assert_true(progress.is_complete(&"beat_pip"))
	assert_false(progress.is_complete(&"other"))


func test_the_next_day_brings_back_only_the_daily_steps() -> void:
	var progress := StoryProgress.new()
	assert_eq(progress.day, 1)
	progress.complete(&"beat_pip")
	progress.complete(StoryProgress.CLASS_STEP)
	progress.complete(StoryProgress.MATCH_STEP)
	progress.start_next_day()
	assert_eq(progress.day, 2)
	assert_true(progress.is_complete(&"beat_pip"))
	assert_false(progress.is_complete(StoryProgress.CLASS_STEP))
	assert_false(progress.is_complete(StoryProgress.MATCH_STEP))
