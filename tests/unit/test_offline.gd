# gdlint: disable=max-public-methods
# (cada test de GUT es un método público)
extends GutTest
## Progreso sin conexión (hito 3).

const NOW := 1_800_000_000

var balance: Balance
var state: GameState


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()
	state.rng_seed = 5


func test_no_last_seen_counts_nothing() -> void:
	assert_eq(Offline.elapsed(state, balance, NOW), 0)


func test_short_absence_counts_nothing() -> void:
	state.last_seen = NOW - 59
	assert_eq(Offline.elapsed(state, balance, NOW), 0)


func test_clock_going_back_counts_nothing() -> void:
	state.last_seen = NOW + 3600
	assert_eq(Offline.elapsed(state, balance, NOW), 0)


func test_absence_is_capped_at_8_hours() -> void:
	state.last_seen = NOW - 2 * 3600
	assert_eq(Offline.elapsed(state, balance, NOW), 7200)
	state.last_seen = NOW - 30 * 3600
	assert_eq(Offline.elapsed(state, balance, NOW), 8 * 3600)


func test_farms_the_highest_cleared_phase_when_safe() -> void:
	state.upgrades = {"auto": 50, "hp": 50}
	state.max_phase_cycle = 6
	var sample := Offline.farm(state, balance)
	assert_eq(sample["phase"], 5)
	assert_gt(sample["kills"], 0)
	assert_true(sample["gold"].is_greater_than(BigNum.new()))


func test_falls_back_to_a_lower_phase_when_the_top_is_unsafe() -> void:
	state.max_phase_cycle = 15
	var sample := Offline.farm(state, balance)
	assert_false(sample.is_empty())
	assert_lt(int(sample["phase"]), 14)


func test_nothing_is_safe_gives_nothing() -> void:
	state.max_phase_cycle = 60
	state.phase = 60
	assert_eq(Offline.farm(state, balance), {})
	assert_eq(Offline.apply(state, balance, 3600), {})


func test_farm_does_not_touch_the_real_state() -> void:
	state.max_phase_cycle = 6
	state.phase = 6
	var before := state.to_dict()
	Offline.farm(state, balance)
	assert_eq(state.to_dict(), before)


func test_apply_scales_gold_to_the_absence() -> void:
	state.upgrades = {"auto": 50, "hp": 50}
	state.max_phase_cycle = 6
	var sample := Offline.farm(state, balance)
	var gains := Offline.apply(state, balance, 3600)
	var expected: float = sample["gold"].to_float() * 60.0
	assert_almost_eq(gains["gold"].to_float(), expected, expected * 1e-6)
	assert_almost_eq(state.gold.to_float(), expected, expected * 1e-6)
	assert_eq(gains["seconds"], 3600)
	assert_eq(gains["phase"], 5)


func test_apply_gives_capped_loot_into_the_inventory() -> void:
	state.upgrades = {"auto": 50, "hp": 50}
	state.max_phase_cycle = 6
	var gains := Offline.apply(state, balance, 8 * 3600)
	assert_eq(gains["items"].size(), 20)
	assert_eq(state.inventory.size() + state.equipped.size(), 20)


func test_apply_with_no_time_gives_nothing() -> void:
	assert_eq(Offline.apply(state, balance, 0), {})


func test_farm_battle_never_meets_the_boss() -> void:
	state.upgrades = {"tap": 1000000}
	state.phase = 10
	var rng := RandomNumberGenerator.new()
	var battle := Battle.new(state, balance, rng)
	battle.farm = true
	for i in 400:
		if battle.has_enemy():
			battle.tap()
		battle.tick()
		assert_false(battle.is_boss)
	assert_eq(state.phase, 10)
