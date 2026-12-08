extends GutTest


func test_round_trip_through_dict() -> void:
	var item := Item.new()
	item.slot = "boots"
	item.rarity = "saga"
	item.level = 23
	item.stats = {"dodge": 2.5, "armor": 7.0}
	item.saga = "ullr"
	var copy := Item.from_dict(JSON.parse_string(JSON.stringify(item.to_dict())))
	assert_eq(copy.slot, "boots")
	assert_eq(copy.rarity, "saga")
	assert_eq(copy.level, 23)
	assert_eq(copy.stats, {"dodge": 2.5, "armor": 7.0})
	assert_eq(copy.saga, "ullr")


func test_from_bad_dict_gives_null() -> void:
	assert_null(Item.from_dict({"slot": "bow"}))
	assert_null(Item.from_dict("nope"))
