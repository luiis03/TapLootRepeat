# gdlint: disable=max-public-methods
# (cada test de GUT es un método público)
extends GutTest
## Mecánicas de jefe por zona (hito 3): puntos débiles, espinas, segunda fase y fin de acto.

const WEAK_TICKS := 60
const THORNS_TICKS := 110

var balance: Balance
var state: GameState
var rng: RandomNumberGenerator


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 7


## Batalla con el jefe de `phase` recién aparecido. Luego el toque vuelve a ser débil para
## que el jefe aguante.
func _boss_at(phase: int) -> Battle:
	state.upgrades = {"tap": 1000000000000, "hp": 1000000000000}
	state.phase = phase
	state.max_phase_cycle = phase
	var battle := Battle.new(state, balance, rng)
	for i in 1000:
		if battle.is_boss and battle.has_enemy():
			state.upgrades["tap"] = 0
			return battle
		if battle.has_enemy():
			battle.tap()
		else:
			battle.tick()
	fail_test("el jefe no apareció")
	return battle


func _types(events: Array[Dictionary]) -> Array:
	return events.map(func(e: Dictionary) -> String: return e["type"])


func _collect(battle: Battle, ticks: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for i in ticks:
		all.append_array(battle.tick())
	return all


func _first(events: Array[Dictionary], type: String) -> Dictionary:
	for e in events:
		if e["type"] == type:
			return e
	return {}


func test_each_zone_has_its_boss() -> void:
	assert_eq(_boss_at(10).boss_id, "kornbock")
	assert_eq(_boss_at(20).boss_id, "tomte")
	assert_eq(_boss_at(30).boss_id, "huldra")
	assert_eq(_boss_at(40).boss_id, "scarecrow")


func test_normal_enemy_has_no_boss_id() -> void:
	state.phase = 20
	assert_eq(Battle.new(state, balance, rng).boss_id, "")


func test_first_boss_only_rings_the_bell() -> void:
	var types := _types(_collect(_boss_at(10), 200))
	assert_true(types.has("bell"))
	assert_false(types.has("weak_point"))
	assert_false(types.has("thorns_warning"))
	assert_false(types.has("boss_phase"))


func test_weak_point_appears_after_6_seconds() -> void:
	var battle := _boss_at(20)
	assert_false(_types(_collect(battle, WEAK_TICKS - 1)).has("weak_point"))
	var event := _first(battle.tick(), "weak_point")
	assert_false(event.is_empty())
	assert_between(int(event["spot"]), 0, 2)
	assert_eq(battle.weak_point, event["spot"])


func test_tap_on_weak_point_deals_five_times_and_consumes_it() -> void:
	var battle := _boss_at(20)
	_collect(battle, WEAK_TICKS)
	var spot := battle.weak_point
	var events := battle.tap(spot)
	assert_true(_types(events).has("weak_hit"))
	var hit := _first(events, "tap_hit")
	var base := ArcherStats.tap_damage(state, balance).to_float()
	if hit["crit"]:
		base *= ArcherStats.crit_mult(state, balance)
	assert_almost_eq(hit["amount"].to_float(), base * 5.0, 1e-6)
	assert_eq(battle.weak_point, -1)


func test_tap_elsewhere_is_a_normal_tap() -> void:
	var battle := _boss_at(20)
	_collect(battle, WEAK_TICKS)
	var other := (battle.weak_point + 1) % 3
	assert_false(_types(battle.tap(other)).has("weak_hit"))
	assert_ne(battle.weak_point, -1)


func test_weak_point_fades_after_2_5_seconds() -> void:
	var battle := _boss_at(20)
	_collect(battle, WEAK_TICKS + 24)
	assert_ne(battle.weak_point, -1)
	battle.tick()
	assert_eq(battle.weak_point, -1)


func test_huldra_has_no_bell_but_thorns() -> void:
	var battle := _boss_at(30)
	var events := _collect(battle, THORNS_TICKS)
	assert_false(_types(events).has("bell"))
	assert_true(_types(events).has("thorns_warning"))
	assert_true(battle.thorns_warning)
	assert_true(_types(_collect(battle, 10)).has("thorns"))
	assert_true(battle.thorns_active)


func test_tap_during_thorns_hurts_archer_and_not_boss() -> void:
	var battle := _boss_at(30)
	_collect(battle, THORNS_TICKS + 10)
	var boss_hp := battle.enemy_hp.to_float()
	var archer_hp := battle.archer_hp.to_float()
	var events := battle.tap()
	var hurt := _first(events, "thorns_hit")
	var expected := ArcherStats.max_hp(state, balance).to_float() * 0.04
	assert_almost_eq(hurt["amount"].to_float(), expected, 1e-3)
	assert_almost_eq(battle.archer_hp.to_float(), archer_hp - expected, 1e-3)
	assert_eq(battle.enemy_hp.to_float(), boss_hp)
	assert_eq(battle.combo, 0.0)


func test_thorns_end_after_3_seconds() -> void:
	var battle := _boss_at(30)
	_collect(battle, THORNS_TICKS + 10)
	assert_true(_types(_collect(battle, 30)).has("thorns_end"))
	assert_false(battle.thorns_active)


func test_boss_enters_second_phase_below_half_and_heals() -> void:
	var battle := _boss_at(30)
	var max_hp := battle.enemy_max_hp.to_float()
	battle.enemy_hp = BigNum.from_float(max_hp * 0.4)
	assert_true(_types(battle.tick()).has("boss_phase"))
	assert_true(battle.boss_second_phase)
	var before := battle.enemy_hp.to_float()
	battle.tick()
	# 1 %/s = 0,1 % por paso; el automático (2) es despreciable frente a la vida del jefe.
	assert_almost_eq(battle.enemy_hp.to_float() - before, max_hp * 0.001, max_hp * 1e-4)


func test_boss_above_half_does_not_heal() -> void:
	var battle := _boss_at(30)
	_collect(battle, 15)
	assert_false(battle.boss_second_phase)
	assert_true(battle.enemy_hp.is_less_than(battle.enemy_max_hp))


func test_scarecrow_uses_all_mechanics() -> void:
	var types := _types(_collect(_boss_at(40), 200))
	for type in ["bell", "weak_point", "thorns_warning"]:
		assert_true(types.has(type), type)


func test_beating_the_scarecrow_clears_the_act() -> void:
	var battle := _boss_at(40)
	battle.enemy_hp = BigNum.from_float(1)
	var events := battle.tap()
	assert_true(_types(events).has("act_cleared"))
	assert_eq(state.phase, 41)


func test_other_bosses_do_not_clear_the_act() -> void:
	var battle := _boss_at(30)
	battle.enemy_hp = BigNum.from_float(1)
	assert_false(_types(battle.tap()).has("act_cleared"))


func test_death_resets_boss_mechanics() -> void:
	var battle := _boss_at(30)
	_collect(battle, THORNS_TICKS + 10)
	state.upgrades["hp"] = 0
	battle.archer_hp = BigNum.from_float(1)
	assert_true(_types(battle.tap()).has("death"))
	assert_false(battle.thorns_active)
	assert_false(battle.is_boss)


func test_frozen_boss_does_not_heal_or_raise_thorns() -> void:
	var battle := _boss_at(30)
	_collect(battle, THORNS_TICKS - 5)
	battle.enemy_hp = BigNum.from_float(battle.enemy_max_hp.to_float() * 0.4)
	battle._frozen_ticks = 20
	var before := battle.enemy_hp.to_float()
	var types := _types(_collect(battle, 10))
	assert_false(types.has("thorns_warning"))
	assert_false(types.has("boss_phase"))
	assert_true(battle.enemy_hp.to_float() <= before)
