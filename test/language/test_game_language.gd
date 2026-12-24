extends GutTest

const PATH := "user://test_settings.cfg"

var _language: GameLanguage


func before_each() -> void:
	_language = GameLanguage.new(PATH)


func after_each() -> void:
	TranslationServer.set_locale("en")
	DirAccess.remove_absolute(PATH)


func test_every_language_is_loaded() -> void:
	var loaded := Array(TranslationServer.get_loaded_locales())
	for code: String in GameLanguage.NAMES:
		assert_true(code == "en" or code in loaded, code)


func test_keeps_the_choice() -> void:
	_language.choose("es")
	assert_eq(_language.current(), "es")
	TranslationServer.set_locale("en")
	GameLanguage.new(PATH).restore()
	assert_eq(_language.current(), "es")


func test_starts_with_the_language_of_the_device() -> void:
	for locales: Array in [["de_AT", "de"], ["es", "es"], ["en_GB", "en"], ["fr_FR", "en"]]:
		TranslationServer.set_locale(locales[0])
		_language.restore()
		assert_eq(_language.current(), locales[1])
	assert_eq(tr("SAVE"), "SAVE", "no French")


func test_ignores_broken_settings() -> void:
	for content: String in ["", "[game]\nlanguage=5", '[game]\nlanguage="xx"']:
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(content)
		file.close()
		_language.restore()
		assert_eq(_language.current(), "en", content)


func test_keeps_other_settings() -> void:
	var settings := ConfigFile.new()
	settings.set_value("sound", "volume", 3)
	settings.save(PATH)
	_language.choose("de")
	settings.load(PATH)
	assert_eq(settings.get_value("sound", "volume"), 3)


func test_menus_and_dialogues_are_translated() -> void:
	TranslationServer.set_locale("de")
	var list: ChoiceList = load("res://src/ui/choice_list.tscn").instantiate()
	add_child_autofree(list)
	list.open(["BAG", "SAVE"])
	assert_eq((list.get_node("Labels") as Label).text, "TASCHE\nSPEICHERN")
	assert_eq(list.size.x, 9.0 * ChoiceList.LETTER_SIZE + 24, "as wide as the translation")

	var box: DialogueBox = load("res://src/dialogue/dialogue_box.tscn").instantiate()
	add_child_autofree(box)
	var dialogue := Dialogue.new()
	dialogue.pages = ["This is sold out."]
	box.open(dialogue)
	assert_eq((box.get_node("Frame/Text") as Label).text, "Das ist ausverkauft.")


func test_values_in_texts_are_translated() -> void:
	TranslationServer.set_locale("es")
	assert_eq(Reward.ITEM_TEXT.filled({"item": "HINT"}).pages[0], "¡Has conseguido: PISTA!")
	assert_eq(Reward.MONEY_TEXT.filled({"money": 5}).pages[0], "¡Has conseguido 5 monedas!")
