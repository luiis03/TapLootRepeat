# gdlint: disable=max-public-methods
# (cada test de GUT es un método público)
extends GutTest

const BELL_TICKS := 80
const WARNING_TICKS := 15

var balance: Balance
var state: GameState
var rng: RandomNumberGenerator


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 7
	# Toque enorme para vencer la fase 10 al instante y vida de sobra para aguantar al jefe.
	state.upgrades = {"tap": 1000000, "hp": 100000}


## Batalla en la fase 10 con los 10 enemigos ya vencidos y el jefe recién aparecido.
func _boss_battle() -> Battle:
	state.phase = 10
	state.max_phase_cycle = 10
	var battle := Battle.new(state, balance, rng)
	for i in 1000:
		if battle.is_boss and battle.has_enemy():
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


func _max_hp() -> float:
	return ArcherStats.max_hp(state, balance).to_float()


func test_boss_spawns_after_last_enemy_of_phase_10() -> void:
	var battle := _boss_battle()
	assert_true(battle.is_boss)
	assert_almost_eq(battle.enemy_hp.to_float(), balance.boss_hp(10).to_float(), 1e-3)
	assert_eq(battle.bell_time_left, -1.0)


func test_bell_rings_after_8_seconds() -> void:
	var battle := _boss_battle()
	assert_false(_types(_collect(battle, BELL_TICKS - 1)).has("bell"))
	assert_true(_types(battle.tick()).has("bell"))
	assert_almost_eq(battle.bell_time_left, 1.5, 1e-6)


func test_shield_during_warning_blocks_bell_hit() -> void:
	var battle := _boss_battle()
	_collect(battle, BELL_TICKS)
	var shield := battle.activate_shield()
	assert_eq(shield, [{"type": "shield", "ok": true}] as Array[Dictionary])
	var hp_before := battle.archer_hp.to_float()
	var events := _collect(battle, WARNING_TICKS)
	assert_true(_types(events).has("blocked"))
	assert_false(_types(events).has("bell_hit"))
	assert_true(battle.archer_hp.to_float() >= hp_before)
	assert_eq(battle.bell_time_left, -1.0)


func test_unanswered_bell_hits_40_percent_of_max_hp() -> void:
	var battle := _boss_battle()
	var events := _collect(battle, BELL_TICKS + WARNING_TICKS)
	var hits := events.filter(func(e: Dictionary) -> bool: return e["type"] == "bell_hit")
	assert_eq(hits.size(), 1)
	assert_almost_eq(hits[0]["amount"].to_float(), _max_hp() * 0.4, 1e-3)


func test_shield_without_warning_is_wasted_and_bell_lands() -> void:
	var battle := _boss_battle()
	_collect(battle, BELL_TICKS - 10)
	assert_eq(battle.activate_shield(), [{"type": "shield", "ok": false}] as Array[Dictionary])
	assert_almost_eq(battle.shield_cooldown, 5.0, 1e-6)
	_collect(battle, 10)
	# La campana suena con el espíritu recargando: pulsarlo no hace nada y el golpe entra.
	assert_eq(battle.activate_shield(), [] as Array[Dictionary])
	assert_true(_types(_collect(battle, WARNING_TICKS)).has("bell_hit"))


func test_fury_at_30_seconds_boosts_normal_hits_but_not_bell() -> void:
	var battle := _boss_battle()
	var base_damage := balance.enemy_damage(10).to_float()
	var hit_ticks: Array[int] = []
	var fury_seen := false
	for t in 400:
		for e in battle.tick():
			if e["type"] == "bell":
				battle.activate_shield()
			elif e["type"] == "fury" and not fury_seen:
				fury_seen = true
				assert_eq(e["level"], 1)
				assert_eq(t + 1, 300)
			elif e["type"] == "archer_hit" and fury_seen and battle.fury_level == 1:
				assert_almost_eq(e["amount"].to_float(), base_damage * 1.5, 1e-3)
				hit_ticks.append(t)
	assert_true(fury_seen)
	assert_true(hit_ticks.size() >= 2)
	assert_eq(hit_ticks[1] - hit_ticks[0], 17)


func test_bell_hit_ignores_fury() -> void:
	var battle := _boss_battle()
	var bell_hits: Array[float] = []
	for t in 380:
		for e in battle.tick():
			if e["type"] == "bell" and t < 290:
				battle.activate_shield()
			elif e["type"] == "bell_hit":
				bell_hits.append(e["amount"].to_float())
	assert_true(battle.fury_level >= 1)
	assert_eq(bell_hits.size(), 1)
	assert_almost_eq(bell_hits[0], _max_hp() * 0.4, 1e-3)


func test_killing_boss_clears_to_phase_11_and_unlocks_harvest() -> void:
	var battle := _boss_battle()
	var events := battle.tap()
	assert_true(_types(events).has("enemy_killed"))
	assert_true(_types(events).has("loot"))
	var cleared := events.filter(func(e: Dictionary) -> bool: return e["type"] == "phase_cleared")
	assert_eq(cleared[0]["phase"], 11)
	assert_false(battle.is_boss)
	assert_true(Economy.can_harvest(state))


func test_dying_to_boss_goes_to_phase_8_and_resets_fury() -> void:
	var battle := _boss_battle()
	for t in 310:
		for e in battle.tick():
			if e["type"] == "bell":
				battle.activate_shield()
	assert_eq(battle.fury_level, 1)
	state.upgrades["hp"] = 0
	battle.archer_hp = BigNum.from_float(0.01)
	var events := _collect(battle, 20)
	assert_true(_types(events).has("death"))
	assert_eq(state.phase, 8)
	assert_false(battle.is_boss)
	assert_eq(battle.fury_level, 0)
	assert_eq(battle.bell_time_left, -1.0)
