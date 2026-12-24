extends GutTest


func test_every_item_fits_into_the_bag() -> void:
	var count := 0
	for file in DirAccess.get_files_at(Item.DIR):
		if file.get_extension() != "tres":
			continue
		count += 1
		var item := Item.find(file.get_basename())
		assert_not_null(item, file)
		assert_eq(item.id(), StringName(file.get_basename()))
		assert_between(item.name.length(), 1, 20, file)
		assert_between(TextPager.paginate([item.description]).size(), 1, 1, file)
		assert_ne(item.description, "", file)
	assert_gt(count, 0)


func test_unknown_items_are_null() -> void:
	for id: StringName in [&"", &"from_another_version", &"../items/scout_letter"]:
		assert_null(Item.find(id), id)
