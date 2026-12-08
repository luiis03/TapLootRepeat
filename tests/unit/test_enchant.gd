extends GutTest

var balance: Balance
var state: GameState
var rng: RandomNumberGenerator


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 5


func _item(rarity: String, stats: Dictionary, level := 1) -> Item:
	var item := Item.new()
	item.slot = "bow"
	item.rarity = rarity
	item.level = level
	item.stats = stats
	return item


func test_reforge_cost_grows_with_rarity_and_reforges() -> void:
	var item := _item("runico", {"tap_pct": 5.0})
	# 5 × oro enemigo fase 1 (2) × k rúnico 4 = 40
	assert_almost_eq(Enchant.reforge_cost(balance, item).to_float(), 40.0, 1e-9)
	item.reforges = 2
	assert_almost_eq(Enchant.reforge_cost(balance, item).to_float(), 90.0, 1e-9)


func test_reforge_changes_only_the_chosen_stat() -> void:
	state.gold = BigNum.from_float(1000.0)
	var item := _item("tosco", {"tap_pct": 5.0, "crit_chance": 2.0})
	assert_true(Enchant.reforge(state, balance, rng, item, "tap_pct"))
	assert_eq(item.stats.size(), 2)
	assert_eq(item.stats.keys()[1], "crit_chance")
	assert_eq(item.stats["crit_chance"], 2.0)
	assert_eq(item.reforges, 1)
	assert_almost_eq(state.gold.to_float(), 990.0, 1e-9)


func test_reforge_never_duplicates_a_stat() -> void:
	state.gold = BigNum.from_float(1e12)
	var item := _item(
		"runico", {"tap_pct": 5.0, "auto_pct": 5.0, "crit_chance": 2.0, "boss_dmg": 5.0}
	)
	for i in 30:
		Enchant.reforge(state, balance, rng, item, item.stats.keys()[0])
		assert_eq(item.stats.size(), 4)


func test_reforge_needs_gold_and_an_existing_stat() -> void:
	var item := _item("tosco", {"tap_pct": 5.0})
	assert_false(Enchant.reforge(state, balance, rng, item, "tap_pct"))
	state.gold = BigNum.from_float(1000.0)
	assert_false(Enchant.reforge(state, balance, rng, item, "dodge"))
	assert_eq(item.reforges, 0)


func test_ascend_tosco_to_tallado_fills_stats() -> void:
	state.gold = BigNum.from_float(1000.0)
	state.materials = {"shard": 6}
	var item := _item("tosco", {"tap_pct": 5.0})
	assert_true(Enchant.ascend(state, balance, rng, item))
	assert_eq(item.rarity, "tallado")
	assert_eq(item.stats.size(), 3)
	assert_eq(item.stats["tap_pct"], 5.0)
	assert_eq(state.material("shard"), 0)
	assert_almost_eq(state.gold.to_float(), 980.0, 1e-9)  # 10 × 2


func test_ascend_tallado_needs_veins_and_dust() -> void:
	state.gold = BigNum.from_float(1000.0)
	state.materials = {"vein": 6}
	var item := _item("tallado", {"tap_pct": 5.0, "auto_pct": 5.0, "boss_dmg": 5.0})
	assert_false(Enchant.ascend(state, balance, rng, item))
	state.materials["dust"] = 1
	assert_true(Enchant.ascend(state, balance, rng, item))
	assert_eq(item.rarity, "runico")
	assert_eq(item.stats.size(), 4)


func test_runico_and_saga_never_ascend() -> void:
	state.gold = BigNum.from_float(1e12)
	state.materials = {"shard": 99, "vein": 99, "dust": 99}
	assert_false(Enchant.ascend(state, balance, rng, _item("runico", {})))
	assert_false(Enchant.ascend(state, balance, rng, _item("saga", {})))
	assert_false(Enchant.can_ascend(balance, _item("runico", {})))
