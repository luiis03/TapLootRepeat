# gdlint: disable=max-public-methods
# (cada test de GUT es un método público)
extends GutTest

var balance: Balance
var state: GameState
var rng: RandomNumberGenerator


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 7


func _battle_at(phase: int) -> Battle:
	state.phase = phase
	state.max_phase_cycle = phase
	return Battle.new(state, balance, rng)


## Avanza hasta que aparece el enemigo (pausa de 0,5 s).
func _spawn(battle: Battle) -> void:
	for i in 10:
		if battle.has_enemy():
			return
		battle.tick()


func _types(events: Array[Dictionary]) -> Array:
	return events.map(func(e: Dictionary) -> String: return e["type"])


func _collect(battle: Battle, ticks: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for i in ticks:
		all.append_array(battle.tick())
	return all


func test_tap_before_enemy_appears_is_ignored() -> void:
	var battle := _battle_at(1)
	assert_false(battle.has_enemy())
	assert_eq(battle.tap(), [] as Array[Dictionary])
	assert_eq(battle.combo, 0.0)


func test_enemy_appears_after_spawn_gap() -> void:
	var battle := _battle_at(1)
	_collect(battle, 4)
	assert_false(battle.has_enemy())
	battle.tick()
	assert_true(battle.has_enemy())
	assert_almost_eq(battle.enemy_hp.to_float(), 10.0, 1e-6)
	assert_eq(battle.enemies_total, 5)


func test_tap_damages_enemy() -> void:
	var battle := _battle_at(1)
	_spawn(battle)
	var events := battle.tap()
	assert_eq(_types(events), ["tap_hit"])
	assert_almost_eq(events[0]["amount"].to_float(), 1.0, 1e-9)
	assert_almost_eq(battle.enemy_hp.to_float(), 9.0, 1e-6)


func test_twenty_taps_fire_combo() -> void:
	var battle := _battle_at(5)
	_spawn(battle)
	var combo_hits := []
	for i in 20:
		for event in battle.tap():
			if event["type"] == "combo_hit":
				combo_hits.append(event)
	assert_eq(combo_hits.size(), 1)
	assert_almost_eq(combo_hits[0]["amount"].to_float(), 10.0, 1e-9)
	assert_eq(battle.combo, 0.0)


func test_combo_decays_after_one_second_without_taps() -> void:
	var battle := _battle_at(5)
	_spawn(battle)
	for i in 10:
		battle.tap()
	assert_almost_eq(battle.combo, 0.5, 1e-9)
	_collect(battle, 10)
	assert_almost_eq(battle.combo, 0.5, 1e-9)
	_collect(battle, 10)
	assert_almost_eq(battle.combo, 0.3, 1e-6)


func test_auto_attack_every_second() -> void:
	var battle := _battle_at(5)
	_spawn(battle)
	var autos := _collect(battle, 10).filter(
		func(e: Dictionary) -> bool: return e["type"] == "auto_hit"
	)
	assert_eq(autos.size(), 1)
	assert_almost_eq(autos[0]["amount"].to_float(), 2.0, 1e-9)


func test_enemy_hits_every_two_seconds() -> void:
	var battle := _battle_at(5)
	_spawn(battle)
	var hits := _collect(battle, 20).filter(
		func(e: Dictionary) -> bool: return e["type"] == "archer_hit"
	)
	assert_eq(hits.size(), 1)
	assert_almost_eq(hits[0]["amount"].to_float(), balance.enemy_damage(5).to_float(), 1e-6)


func test_clearing_phase_advances_and_pays_gold() -> void:
	var battle := _battle_at(1)
	var cleared: Array[Dictionary] = []
	var gold_events := 0
	for i in 2000:
		var events := battle.tick()
		events.append_array(battle.tap())
		for event in events:
			if event["type"] == "enemy_killed":
				gold_events += 1
			if event["type"] == "phase_cleared":
				cleared.append(event)
		if not cleared.is_empty():
			break
	assert_eq(cleared.size(), 1)
	assert_eq(cleared[0]["phase"], 2)
	assert_eq(state.phase, 2)
	assert_eq(state.max_phase_cycle, 2)
	assert_eq(gold_events, 5)
	assert_almost_eq(state.gold.to_float(), 10.0, 1e-6)


func test_death_goes_back_two_phases() -> void:
	var battle := _battle_at(5)
	_spawn(battle)
	battle.archer_hp = BigNum.from_float(0.01)
	var deaths := _collect(battle, 20).filter(
		func(e: Dictionary) -> bool: return e["type"] == "death"
	)
	assert_eq(deaths.size(), 1)
	assert_eq(deaths[0]["phase"], 3)
	assert_eq(state.phase, 3)
	assert_almost_eq(battle.archer_hp.to_float(), 50.0, 1e-6)
	assert_false(battle.has_enemy())


func test_death_never_leaves_the_zone() -> void:
	var battle := _battle_at(11)
	_spawn(battle)
	battle.archer_hp = BigNum.from_float(0.01)
	_collect(battle, 20)
	assert_eq(state.phase, 11)


func test_first_drop_goes_to_its_empty_slot() -> void:
	var battle := _battle_at(1)
	var loot: Array[Dictionary] = []
	for i in 20000:
		var events := battle.tick()
		events.append_array(battle.tap())
		for event in events:
			if event["type"] == "loot":
				loot.append(event)
		if not loot.is_empty():
			break
	assert_eq(loot.size(), 1)
	assert_eq(loot[0]["result"], "equipped")
	var item: Item = loot[0]["item"]
	assert_eq(state.equipped[item.slot], item)
