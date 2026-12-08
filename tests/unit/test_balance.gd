extends GutTest

var balance: Balance


func before_each() -> void:
	balance = Balance.load_default()


func test_enemy_hp_grows_per_phase() -> void:
	assert_almost_eq(balance.enemy_hp(1).to_float(), 10.0, 1e-6)
	assert_almost_eq(balance.enemy_hp(3).to_float(), 24.025, 1e-6)


func test_enemies_in_phase_between_5_and_10() -> void:
	assert_eq(balance.enemies_in_phase(1), 5)
	assert_eq(balance.enemies_in_phase(10), 10)
	assert_eq(balance.enemies_in_phase(40), 10)


func test_boss() -> void:
	var expected := balance.enemy_hp(10).to_float() * 12.0
	assert_almost_eq(balance.boss_hp(10).to_float(), expected, expected * 1e-9)
	assert_almost_eq(
		balance.boss_gold(10).to_float(), balance.enemy_gold(10).to_float() * 10.0, 1e-6
	)
	assert_true(balance.is_boss_phase(10))
	assert_false(balance.is_boss_phase(11))


func test_enemy_damage_and_gold() -> void:
	assert_almost_eq(balance.enemy_damage(2).to_float(), 2.8, 1e-6)
	assert_almost_eq(balance.enemy_gold(2).to_float(), 3.0, 1e-6)


func test_zone_start() -> void:
	assert_eq(balance.zone_start(10), 1)
	assert_eq(balance.zone_start(11), 11)
	assert_eq(balance.zone_start(20), 11)


func test_upgrades() -> void:
	assert_eq(balance.upgrade_ids(), ["tap", "auto", "hp", "ravens", "wolf"] as Array[String])
	assert_almost_eq(balance.upgrade_cost("tap", 0).to_float(), 5.0, 1e-6)
	assert_almost_eq(balance.upgrade_cost("tap", 2).to_float(), 6.6125, 1e-6)
	assert_almost_eq(balance.upgrade_bonus("auto", 3), 6.0, 1e-9)


func test_talents_and_seeds() -> void:
	assert_eq(balance.talent_ids(), ["tap", "auto", "gold"] as Array[String])
	assert_eq(balance.talent_max_level("gold"), 5)
	assert_eq(balance.talent_cost(0), 1)
	assert_almost_eq(balance.talent_bonus("tap", 3), 0.3, 1e-9)
	assert_eq(balance.seeds_for(11), 12)


func test_unknown_keys_are_errors() -> void:
	assert_eq(balance.param("nope"), 0.0)
	assert_eq(balance.upgrade_bonus("nope", 1), 0.0)
	assert_push_error_count(2)


func test_rarities_in_order_with_quality() -> void:
	assert_eq(balance.rarity_ids(), ["tosco", "tallado", "runico", "saga", "divino"])
	assert_almost_eq(balance.rarity("runico")["quality"], 1.3, 1e-9)
	assert_eq(balance.rarity_index("saga"), 3)


func test_stats_by_slot_follow_affinity() -> void:
	assert_eq(
		balance.stat_ids_for_slot("amulet"),
		["crit_dmg", "boss_dmg", "hp_pct", "gold_pct", "find_pct", "seeds_pct"]
	)
	assert_false(balance.stat_ids_for_slot("bow").has("seeds_pct"))
	assert_eq(balance.slot_ids(), ["bow", "hood", "cape", "bracers", "boots", "amulet"])


func test_stat_cap_zero_means_none() -> void:
	assert_eq(balance.stat_cap("crit_chance"), 50.0)
	assert_eq(balance.stat_cap("tap_pct"), INF)


func test_stat_level_scaling() -> void:
	assert_almost_eq(balance.stat_level_mult("tap_pct", 11), 3.0, 1e-9)
	assert_almost_eq(balance.stat_level_mult("dodge", 11), 1.0, 1e-9)
