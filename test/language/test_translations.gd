extends GutTest
## Every text has a translation that fits on the screen. See docs/LANGUAGES.md.

const FONT: FontFile = preload("res://assets/fonts/press_start_2p.ttf")
## The most letters for a property.
const LIMITS: Dictionary[String, int] = {
	"name": 20,
	"type": 18,
	"description": TextPager.COLUMNS,
	"empty_text": TextPager.COLUMNS * TextPager.ROWS,
	"label": 27,
	"right_answer": 27,
	"wrong_answers": 27,
	"status": 9,
	"label_text": 27,
}

var _texts := GameTexts.new()


func before_all() -> void:
	_texts.add_path("res://src")
	_texts.add_lists()


func after_each() -> void:
	TranslationServer.set_locale("en")


func test_finds_the_texts() -> void:
	for text: String in [
		"BAG",
		"A: BUY",
		"LUCKY COIN",
		"CHECKMATE",
		"CHECK!",
		"YOUR TURN",
		"Do you want to give up?",
		"You got the {item}!",
		"The game was saved.",
		"The school is still closed.",
		"That is right!",
		"LET'S PLAY!",
		"Italian Game",
		"A crack in the ice!",
	]:
		assert_has(_texts.texts, text)


func test_every_language_has_exactly_the_texts_of_the_game() -> void:
	for code in _codes():
		var translation := _translation(code)
		assert_eq(translation.locale, code)
		var keys := Array(translation.get_message_list())
		for text in _texts.texts:
			assert_true(text in keys, '%s: no translation for "%s"' % [code, text])
			assert_ne(String(translation.get_message(text)), "", text)
		for key: String in keys:
			assert_true(key in _texts.texts, '%s: "%s" is not in the game' % [code, key])


func test_translations_have_the_same_values() -> void:
	for code in _codes():
		for text in _texts.texts:
			assert_eq(_values(_translate(code, text)), _values(text), text)


func test_translations_fit_on_the_screen() -> void:
	for code: String in GameLanguage.NAMES:
		for text in _texts.texts:
			var translated := _translate(code, text)
			for property: String in _texts.texts[text]:
				var limit: int = LIMITS.get(property, translated.length())
				assert_true(
					translated.length() <= limit, "%s %s: %s" % [code, property, translated]
				)
			for word in translated.replace("\n", " ").split(" "):
				assert_true(word.length() <= TextPager.COLUMNS, word)


func test_the_font_has_all_letters() -> void:
	for code: String in GameLanguage.NAMES:
		var letters := GameLanguage.NAMES[code]
		for text in _texts.texts:
			letters += _translate(code, text).replace("\n", "")
		for letter in letters:
			assert_true(FONT.has_char(letter.unicode_at(0)), "%s: %s" % [code, letter])


## The teachers use the same names as the lessons.
func test_choices_and_topics_have_the_same_name() -> void:
	for code: String in GameLanguage.NAMES:
		for text in _texts.texts:
			if "title" in _texts.texts[text]:
				assert_eq(_translate(code, text.to_upper()), _translate(code, text).to_upper())


## Both texts of a line need a space between them.
func test_the_lines_of_the_bag_and_the_shop_fit() -> void:
	var notes: Array[String] = ["ON", "SOLD", "x99"]
	var actions: Array[String] = ["A: USE", "A: STOP", "A: OPEN", "A: BUY"]
	for code: String in GameLanguage.NAMES:
		TranslationServer.set_locale(code)
		for file in ResourceLoader.list_directory(Item.DIR):
			var item := Item.find(file.get_basename())
			if item == null:
				continue
			for note in notes + ([str(item.price)] as Array[String]):
				assert_lt(tr(item.name).length() + tr(note).length(), ItemScreen.COLUMNS, item.name)
			for action in actions:
				assert_lt(
					item.type_text().length() + tr(action).length(),
					TextPager.COLUMNS,
					"%s: %s %s" % [code, item.type_text(), tr(action)]
				)


## A label with the title is left of the coins.
func test_the_header_of_the_bag_and_the_shop_fits() -> void:
	for code: String in GameLanguage.NAMES:
		for title: String in ["BAG", "SHOP"]:
			assert_lte(_translate(code, title).length(), 10, code)
		var money := _translate(code, "{money} COINS").format({"money": Inventory.MAX_MONEY})
		assert_lte(money.length(), 16, code)


func _codes() -> Array[String]:
	var codes: Array[String] = GameLanguage.NAMES.keys()
	codes.erase("en")
	return codes


func _translation(code: String) -> Translation:
	return load("res://src/language/%s.po" % code)


## English texts are the keys.
func _translate(code: String, text: String) -> String:
	return text if code == "en" else String(_translation(code).get_message(text))


## The names in braces.
func _values(text: String) -> Array:
	var found := RegEx.create_from_string("\\{\\w+\\}").search_all(text)
	var values := found.map(func(value: RegExMatch) -> String: return value.get_string())
	values.sort()
	return values
