extends GutTest

var balance: Balance
var state: GameState


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()


func test_base_stats() -> void:
	assert_almost_eq(ArcherStats.tap_damage(state, balance).to_float(), 1.0, 1e-9)
	assert_almost_eq(ArcherStats.auto_damage(state, balance).to_float(), 2.0, 1e-9)
	assert_almost_eq(ArcherStats.max_hp(state, balance).to_float(), 50.0, 1e-9)
	assert_almost_eq(ArcherStats.gold_mult(state, balance), 1.0, 1e-9)


func _equip(slot: String, stats: Dictionary, level := 1) -> void:
	var item := Item.new()
	item.slot = slot
	item.rarity = "tosco"
	item.level = level
	item.stats = stats
	state.equipped[slot] = item


func test_tap_damage_with_upgrade_bow_and_talent() -> void:
	state.upgrades = {"tap": 2}
	_equip("bow", {"tap_pct": 30.0})
	_equip("bracers", {"tap_pct": 20.0})
	state.talents = {"tap": 1}
	assert_almost_eq(ArcherStats.tap_damage(state, balance).to_float(), 4.95, 1e-9)


func test_auto_damage_with_upgrade_and_bow() -> void:
	state.upgrades = {"auto": 1}
	_equip("bow", {"auto_pct": 10.0, "tap_pct": 99.0})
	assert_almost_eq(ArcherStats.auto_damage(state, balance).to_float(), 4.4, 1e-9)


func test_max_hp_and_gold_mult() -> void:
	state.upgrades = {"hp": 3}
	state.talents = {"gold": 2}
	assert_almost_eq(ArcherStats.max_hp(state, balance).to_float(), 80.0, 1e-9)
	assert_almost_eq(ArcherStats.gold_mult(state, balance), 1.2, 1e-9)


func test_stat_sum_is_capped() -> void:
	_equip("bow", {"crit_chance": 30.0})
	_equip("hood", {"crit_chance": 30.0})
	assert_almost_eq(ArcherStats.stat(state, balance, "crit_chance"), 50.0, 1e-9)
	assert_almost_eq(ArcherStats.stat(state, balance, "dodge"), 0.0, 1e-9)


func test_hp_gold_find_and_seeds_from_gear() -> void:
	_equip("amulet", {"hp_pct": 50.0, "gold_pct": 20.0, "find_pct": 10.0, "seeds_pct": 5.0})
	state.talents = {"gold": 1}
	assert_almost_eq(ArcherStats.max_hp(state, balance).to_float(), 75.0, 1e-9)
	assert_almost_eq(ArcherStats.gold_mult(state, balance), 1.3, 1e-9)
	assert_almost_eq(ArcherStats.stat(state, balance, "find_pct"), 10.0, 1e-9)


func test_crit_multiplier() -> void:
	_equip("amulet", {"crit_dmg": 50.0})
	assert_almost_eq(ArcherStats.crit_mult(state, balance), 2.0, 1e-9)


func test_armor_reduction_fades_with_phase() -> void:
	_equip("cape", {"armor": 10.0}, 5)
	_equip("boots", {"armor": 10.0}, 5)
	# a = 0.2 en la fase del objeto -> 0.2 / 1.2
	assert_almost_eq(ArcherStats.armor_reduction(state, balance, 5), 0.2 / 1.2, 1e-9)
	var a := 0.2 / 1.4
	assert_almost_eq(ArcherStats.armor_reduction(state, balance, 6), a / (1.0 + a), 1e-9)


func test_armor_reduction_is_capped() -> void:
	_equip("cape", {"armor": 900.0})
	assert_almost_eq(ArcherStats.armor_reduction(state, balance, 1), 0.75, 1e-9)
	assert_almost_eq(ArcherStats.armor_reduction(GameState.new(), balance, 1), 0.0, 1e-9)
