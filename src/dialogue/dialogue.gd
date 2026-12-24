class_name Dialogue
extends Resource
## Text for the dialogue box, with optional choices after the last page.

## Every entry starts on a new page. Long text wraps by itself.
## Choices need at least one page.
@export_multiline var pages: Array[String] = []
## At most 6.
@export var choices: Array[DialogueChoice] = []


## A translated copy with values in place of their names in braces, e.g. {day}.
func filled(values: Dictionary) -> Dialogue:
	var translated := {}
	for key: String in values:
		translated[key] = tr(str(values[key]))
	var copy := Dialogue.new()
	copy.choices = choices
	for page in pages:
		copy.pages.append(tr(page).format(translated))
	return copy


## A copy with more pages before the choices.
func extended(more_pages: Array[String]) -> Dialogue:
	var copy := Dialogue.new()
	copy.pages = pages + more_pages
	copy.choices = choices
	return copy
