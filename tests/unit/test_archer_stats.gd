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


func test_tap_damage_with_upgrade_bow_and_talent() -> void:
	state.upgrades = {"tap": 2}
	state.bow_pct = 50.0
	state.talents = {"tap": 1}
	assert_almost_eq(ArcherStats.tap_damage(state, balance).to_float(), 4.95, 1e-9)


func test_auto_damage_with_upgrade_and_bow() -> void:
	state.upgrades = {"auto": 1}
	state.bow_pct = 10.0
	assert_almost_eq(ArcherStats.auto_damage(state, balance).to_float(), 4.4, 1e-9)


func test_max_hp_and_gold_mult() -> void:
	state.upgrades = {"hp": 3}
	state.talents = {"gold": 2}
	assert_almost_eq(ArcherStats.max_hp(state, balance).to_float(), 80.0, 1e-9)
	assert_almost_eq(ArcherStats.gold_mult(state, balance), 1.2, 1e-9)
