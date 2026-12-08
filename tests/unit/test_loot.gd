extends GutTest

var balance: Balance
var rng: RandomNumberGenerator


func before_each() -> void:
	balance = Balance.load_default()
	rng = RandomNumberGenerator.new()
	rng.seed = 1


func test_drop_chance_grows_with_find_and_is_capped() -> void:
	assert_almost_eq(Loot.drop_chance(balance, 0.0), 0.08, 1e-9)
	assert_almost_eq(Loot.drop_chance(balance, 50.0), 0.12, 1e-9)
	assert_almost_eq(Loot.drop_chance(balance, 500.0), 0.20, 1e-9)


func test_enemy_drop_rate_near_8_percent() -> void:
	var drops := 0
	for i in 2000:
		if Loot.roll_enemy(balance, rng, 1, 0.0) != null:
			drops += 1
	assert_between(drops, 120, 200)


func test_rarity_weights_scale_with_phase_and_lock_divine() -> void:
	var w1 := Loot.rarity_weights(balance, 1, false)
	var w21 := Loot.rarity_weights(balance, 21, false)
	assert_almost_eq(w1["runico"], 4.5, 1e-9)
	assert_almost_eq(w21["runico"], 9.0, 1e-9)
	assert_almost_eq(w21["tosco"], 70.0, 1e-9)
	assert_almost_eq(Loot.rarity_weights(balance, 999, false)["saga"], 2.0, 1e-9)
	assert_eq(w1["divino"], 0.0)


func test_boss_never_drops_tosco() -> void:
	for i in 300:
		assert_ne(Loot.roll_rarity(balance, rng, 10, true), "tosco")


func test_item_has_distinct_stats_from_its_slot_pool() -> void:
	for i in 200:
		var item := Loot.make_item(balance, rng, "runico", 5)
		assert_eq(item.stats.size(), 4)
		for id: String in item.stats:
			assert_true(balance.stat_ids_for_slot(item.slot).has(id), "%s en %s" % [id, item.slot])
		assert_eq(item.level, 5)
		assert_eq(item.saga, "")


func test_tosco_has_one_or_two_stats() -> void:
	var sizes := {}
	for i in 100:
		sizes[Loot.make_item(balance, rng, "tosco", 1).stats.size()] = true
	assert_true(sizes.has(1) and sizes.has(2))
	assert_eq(sizes.keys().size(), 2)


func test_stat_values_use_quality_and_level() -> void:
	for i in 200:
		var item := Loot.make_item(balance, rng, "saga", 11, "bow")
		if item.stats.has("tap_pct"):
			# 4–10 × q 1.5 × s(11) = 3
			assert_between(item.stats["tap_pct"], 18.0, 45.0)
		if item.stats.has("crit_chance"):
			assert_between(item.stats["crit_chance"], 1.5, 4.5)  # no escala
	assert_ne(Loot.make_item(balance, rng, "saga", 1).saga, "")


func test_boss_drops_one_to_three_items() -> void:
	var state := GameState.new()
	state.phase = 10
	state.bosses_beaten = 1
	var counts := {}
	for i in 300:
		counts[Loot.roll_boss(balance, rng, state).size()] = true
	assert_eq(counts.keys().size(), 3)


func test_first_boss_guarantees_a_runico_or_better() -> void:
	for i in 50:
		var state := GameState.new()
		state.phase = 10
		var best := -1
		for item in Loot.roll_boss(balance, rng, state):
			best = maxi(best, balance.rarity_index(item.rarity))
		assert_true(best >= balance.rarity_index("runico"))
		assert_eq(state.bosses_beaten, 1)


func test_saga_pity_after_12_bosses_without_saga() -> void:
	var state := GameState.new()
	state.phase = 10
	state.bosses_beaten = 5
	state.saga_pity = 12
	var items := Loot.roll_boss(balance, rng, state)
	assert_true(items.any(func(it: Item) -> bool: return it.rarity == "saga"))
	assert_eq(state.saga_pity, 0)


func test_pity_counts_bosses_without_saga() -> void:
	var state := GameState.new()
	state.phase = 10
	state.bosses_beaten = 5
	var without := 0
	for i in 20:
		var had_saga := Loot.roll_boss(balance, rng, state).any(
			func(it: Item) -> bool: return it.rarity == "saga"
		)
		without = 0 if had_saga else without + 1
		assert_eq(state.saga_pity, without)
