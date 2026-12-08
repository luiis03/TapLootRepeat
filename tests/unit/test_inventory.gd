extends GutTest

var balance: Balance
var state: GameState


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()


func _item(slot: String, rarity: String, stats: Dictionary, level := 1) -> Item:
	var item := Item.new()
	item.slot = slot
	item.rarity = rarity
	item.stats = stats
	item.level = level
	return item


func test_first_item_of_a_slot_is_equipped() -> void:
	var bow := _item("bow", "tosco", {"tap_pct": 5.0})
	assert_eq(Inventory.receive(state, balance, bow), "equipped")
	assert_eq(state.equipped["bow"], bow)
	assert_true(state.inventory.is_empty())


func test_item_for_occupied_slot_is_stored() -> void:
	Inventory.receive(state, balance, _item("bow", "tosco", {"tap_pct": 5.0}))
	assert_eq(Inventory.receive(state, balance, _item("bow", "tallado", {})), "stored")
	assert_eq(state.inventory.size(), 1)


func test_auto_scrap_up_to_chosen_rarity() -> void:
	Inventory.receive(state, balance, _item("bow", "tosco", {}))
	state.auto_scrap = balance.rarity_index("tallado")
	assert_eq(Inventory.receive(state, balance, _item("bow", "tallado", {})), "scrapped")
	assert_eq(state.material("shard"), 1)
	assert_eq(state.material("vein"), 1)
	assert_eq(Inventory.receive(state, balance, _item("bow", "runico", {})), "stored")


func test_full_inventory_scraps_instead_of_losing() -> void:
	Inventory.receive(state, balance, _item("bow", "tosco", {}))
	for i in int(balance.param("inventory_slots")):
		Inventory.receive(state, balance, _item("bow", "tosco", {}))
	assert_eq(state.inventory.size(), 40)
	assert_eq(Inventory.receive(state, balance, _item("bow", "saga", {})), "scrapped")
	assert_eq(state.material("dust"), 3)


func test_equip_swaps_with_inventory() -> void:
	var old := _item("bow", "tosco", {"tap_pct": 5.0})
	var new := _item("bow", "runico", {"tap_pct": 9.0})
	Inventory.receive(state, balance, old)
	Inventory.receive(state, balance, new)
	assert_true(Inventory.equip(state, 0))
	assert_eq(state.equipped["bow"], new)
	assert_eq(state.inventory, [old])
	assert_false(Inventory.equip(state, 5))


func test_equip_into_empty_slot_removes_from_inventory() -> void:
	state.inventory.append(_item("boots", "tosco", {}))
	assert_true(Inventory.equip(state, 0))
	assert_true(state.inventory.is_empty())


func test_scrap_gives_materials_of_its_rarity() -> void:
	state.inventory.append(_item("bow", "runico", {}))
	assert_true(Inventory.scrap(state, balance, 0))
	assert_eq(state.material("dust"), 1)
	assert_eq(state.material("vein"), 2)
	assert_true(state.inventory.is_empty())
	assert_false(Inventory.scrap(state, balance, 0))


func test_score_weights_stats_against_their_average() -> void:
	# tap_pct medio 7 y peso 1; hp_pct medio 8.5 y peso 0.7
	var item := _item("cape", "tosco", {"tap_pct": 7.0, "hp_pct": 8.5})
	assert_almost_eq(Inventory.score(balance, item), 1.7, 1e-9)
	item.saga = "ullr"
	assert_almost_eq(Inventory.score(balance, item), 3.7, 1e-9)


func test_score_divides_scaling_stats_by_level() -> void:
	var item := _item("bow", "tosco", {"tap_pct": 21.0}, 11)  # 7 × s(11) = 21
	assert_almost_eq(Inventory.score(balance, item), 1.0, 1e-9)


func test_compare_with_equipped() -> void:
	var item := _item("bow", "tosco", {"tap_pct": 7.0})
	assert_eq(Inventory.compare(state, balance, item), 1)  # hueco vacío
	state.equipped["bow"] = _item("bow", "tosco", {"tap_pct": 7.0})
	assert_eq(Inventory.compare(state, balance, item), 0)
	assert_eq(Inventory.compare(state, balance, _item("bow", "tosco", {"tap_pct": 8.0})), 1)
	assert_eq(Inventory.compare(state, balance, _item("bow", "tosco", {"tap_pct": 6.0})), -1)
	assert_eq(Inventory.compare(state, balance, _item("bow", "tosco", {"tap_pct": 7.1})), 0)


func test_auto_scrap_never_destroys_a_saga() -> void:
	Inventory.receive(state, balance, _item("bow", "tosco", {}))
	state.auto_scrap = balance.rarity_index("saga")  # valor fuera de rango (partida vieja)
	assert_eq(Inventory.receive(state, balance, _item("bow", "saga", {})), "stored")
	assert_eq(Inventory.receive(state, balance, _item("bow", "runico", {})), "scrapped")


func test_drop_unknown_removes_items_the_tables_do_not_know() -> void:
	state.equipped["bow"] = _item("bow", "tosco", {"tap_pct": 5.0})
	state.equipped["hood"] = _item("hood", "mitico", {})
	state.equipped["cape"] = _item("boots", "tosco", {})
	state.inventory.append(_item("bow", "tosco", {"old_stat": 1.0}))
	state.inventory.append(_item("", "tosco", {}))
	state.inventory.append(_item("boots", "runico", {"dodge": 2.0}))
	Inventory.drop_unknown(state, balance)
	assert_eq(state.equipped.keys(), ["bow"])
	assert_eq(state.inventory.size(), 1)
	assert_eq(state.inventory[0].slot, "boots")
