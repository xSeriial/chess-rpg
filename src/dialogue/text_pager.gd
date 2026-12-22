class_name TextPager
extends RefCounted
## Splits text into pages that fit into the text box. The pixel font is monospaced.

const COLUMNS := 26
const ROWS := 2


## Every text starts on a new page and gets more pages if it is too long.
static func paginate(texts: Array[String]) -> Array[String]:
	var pages: Array[String] = []
	for text in texts:
		var lines := wrap_lines(text.strip_edges(false))
		for start in range(0, lines.size(), ROWS):
			pages.append("\n".join(lines.slice(start, start + ROWS)))
	return pages


## Breaks at spaces and keeps line breaks. Words longer than a line are cut.
static func wrap_lines(text: String) -> Array[String]:
	var lines: Array[String] = []
	for paragraph in text.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			if line and line.length() + 1 + word.length() > COLUMNS:
				lines.append(line)
				line = ""
			line += " " + word if line else word
			while line.length() > COLUMNS:
				lines.append(line.left(COLUMNS))
				line = line.substr(COLUMNS)
		lines.append(line)
	return lines
