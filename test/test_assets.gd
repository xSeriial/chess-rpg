extends GutTest
## Art can be replaced at any time, so names and sizes must match assets/README.md.

const README := "res://assets/README.md"


func test_art_has_the_documented_size() -> void:
	var row := RegEx.create_from_string("\\| `(\\S+\\.png)` \\| (\\d+)x(\\d+) \\|")
	var rows := row.search_all(FileAccess.get_file_as_string(README))
	assert_gt(rows.size(), 0, "sizes in the README")
	for entry in rows:
		var texture: Texture2D = load("res://assets/" + entry.get_string(1))
		assert_not_null(texture, entry.get_string(1))
		if texture:
			var size := Vector2i(entry.get_string(2).to_int(), entry.get_string(3).to_int())
			assert_eq(Vector2i(texture.get_size()), size, entry.get_string(1))
