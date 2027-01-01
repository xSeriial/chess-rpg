extends GutTest

const PATH := "user://test_settings.cfg"
const PLAYER := "characters/player.png"

var _art: ArtStyle


func before_each() -> void:
	_art = ArtStyle.new(PATH)


func after_each() -> void:
	_art.choose(ArtStyle.NORMAL)
	DirAccess.remove_absolute(PATH)


func test_every_draft_has_the_size_of_the_normal_art() -> void:
	var drafts := ArtStyle.drafts()
	assert_has(drafts, PLAYER)
	for path in drafts:
		assert_true(ResourceLoader.exists(ArtStyle.DIR + path), path)
		assert_eq(_file(ArtStyle.DRAFT_DIR, path).get_size(), _file(ArtStyle.DIR, path).get_size())


func test_every_picture_has_a_draft_of_its_own() -> void:
	var drafts := ArtStyle.drafts()
	for folder in ResourceLoader.list_directory(ArtStyle.DIR):
		if not folder.ends_with("/") or folder in ["drafts/", "fonts/"]:
			continue
		var files := ResourceLoader.list_directory(ArtStyle.DIR + folder)
		var pictures := {}
		for file in files:
			assert_has(drafts, folder + file)
			pictures[_file(ArtStyle.DRAFT_DIR, folder + file).get_data()] = file
		assert_eq(pictures.size(), files.size(), "no two look the same in " + folder)


## Without a display the engine does not replace textures, so this only looks at the files.
func test_uses_the_drafts_and_the_normal_art() -> void:
	const NO_DRAFT := "fonts/press_start_2p.ttf"
	assert_eq(_art.current(), ArtStyle.NORMAL)
	assert_eq(ArtStyle.file_of(PLAYER), "res://assets/characters/player.png")
	_art.choose(ArtStyle.DRAFTS)
	assert_eq(ArtStyle.file_of(PLAYER), "res://assets/drafts/characters/player.png")
	assert_eq(ArtStyle.file_of(NO_DRAFT), "res://assets/fonts/press_start_2p.ttf")
	_art.choose(ArtStyle.NORMAL)
	assert_eq(ArtStyle.file_of(PLAYER), "res://assets/characters/player.png")


func test_keeps_the_choice_and_other_settings() -> void:
	GameLanguage.new(PATH).choose("en")
	_art.choose(ArtStyle.DRAFTS)
	var settings := ConfigFile.new()
	settings.load(PATH)
	assert_eq(settings.get_value(GameLanguage.SECTION, GameLanguage.KEY), "en")
	var stored := FileAccess.get_file_as_string(PATH)
	_art.choose(ArtStyle.NORMAL)
	_write(stored)
	ArtStyle.new(PATH).restore()
	assert_eq(_art.current(), ArtStyle.DRAFTS)


func test_ignores_broken_settings() -> void:
	for content: String in ["", "[game]\nart=5", '[game]\nart="xx"']:
		_write(content)
		_art.restore()
		assert_eq(_art.current(), ArtStyle.NORMAL, content)


func _write(content: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(content)
	file.close()


## The picture in the file, whatever is shown now.
func _file(folder: String, path: String) -> Image:
	var mode := ResourceLoader.CACHE_MODE_IGNORE
	return (ResourceLoader.load(folder + path, "", mode) as Texture2D).get_image()
