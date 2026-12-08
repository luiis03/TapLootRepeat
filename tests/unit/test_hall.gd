extends GutTest

var balance: Balance
var state: GameState


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()


func _saga(effect: String, rarity := "saga", slot := "boots") -> Item:
	var item := Item.new()
	item.slot = slot
	item.rarity = rarity
	item.saga = effect
	return item


func test_records_effects_and_keeps_best_tier() -> void:
	Hall.record(state, _saga("ullr"))
	Hall.record(state, _saga("ullr", "divino", "bow"))
	Hall.record(state, _saga("ullr"))
	Hall.record(state, Item.new())
	assert_eq(state.hall, {"ullr": {"tier": 2, "slot": "boots"}})


func test_damage_bonus_per_saga() -> void:
	assert_almost_eq(Hall.damage_mult(state, balance), 1.0, 1e-9)
	Hall.record(state, _saga("ullr"))
	Hall.record(state, _saga("thor", "divino"))
	assert_almost_eq(Hall.damage_mult(state, balance), 1.15, 1e-9)


func test_hall_bonus_multiplies_damage() -> void:
	Hall.record(state, _saga("ullr"))
	assert_almost_eq(ArcherStats.tap_damage(state, balance).to_float(), 1.05, 1e-9)


func test_start_item_is_a_level_1_copy_in_its_slot() -> void:
	var rng := RandomNumberGenerator.new()
	assert_null(Hall.start_item(state, balance, rng))
	Hall.record(state, _saga("skadi", "saga", "hood"))
	state.hall_start = "skadi"
	var item := Hall.start_item(state, balance, rng)
	assert_eq([item.slot, item.rarity, item.level, item.saga], ["hood", "saga", 1, "skadi"])
	assert_eq(item.stats.size(), 4)


func test_received_sagas_are_recorded_even_if_scrapped() -> void:
	state.equipped["boots"] = Item.new()
	state.auto_scrap = 2
	Inventory.receive(state, balance, _saga("fenrir", "saga"))
	assert_true(state.hall.has("fenrir"))


func test_harvest_starts_with_the_chosen_saga() -> void:
	state.max_phase_cycle = 11
	Hall.record(state, _saga("thor", "saga", "amulet"))
	state.hall_start = "thor"
	Economy.harvest(state, balance)
	assert_eq(state.equipped.size(), 1)
	assert_eq(state.equipped["amulet"].saga, "thor")
	assert_true(state.hall.has("thor"))


func test_undiscovered_sagas_weigh_more() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var hall := {"ullr": {"tier": 1, "slot": "bow"}}
	var counts := {}
	for i in 2000:
		var effect := Loot.make_item(balance, rng, "saga", 1, "bow", hall).saga
		counts[effect] = counts.get(effect, 0) + 1
	# pesos 1 : 3 : 3 : 3 -> ullr ≈ 10 %
	assert_between(counts["ullr"], 120, 290)
