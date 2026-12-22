class_name Dialogue
extends Resource
## Text for the dialogue box, with optional choices after the last page.

## Every entry starts on a new page. Long text wraps by itself.
## Choices need at least one page.
@export_multiline var pages: Array[String] = []
## At most 6.
@export var choices: Array[DialogueChoice] = []
