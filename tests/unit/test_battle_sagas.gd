extends GutTest
## Efectos Saga en combate: Flecha de Ullr, Ira de Thor y Aliento de Skadi.

var balance: Balance
var state: GameState
var rng: RandomNumberGenerator


func before_each() -> void:
	balance = Balance.load_default()
	# sin hitos de mejora: los tests cuentan el daño exacto (nivel 99 de toque = 100 de daño)
	balance._params["upgrade_milestone_every"] = 1000000.0
	state = GameState.new()
	state.upgrades = {"hp": 300}
	rng = RandomNumberGenerator.new()
	rng.seed = 7


func _equip(effect: String, rarity := "saga", slot := "amulet") -> void:
	var item := Item.new()
	item.slot = slot
	item.rarity = rarity
	item.saga = effect
	state.equipped[slot] = item


func _battle_at(phase: int) -> Battle:
	state.phase = phase
	state.max_phase_cycle = phase
	var battle := Battle.new(state, balance, rng)
	_spawn(battle)
	return battle


func _spawn(battle: Battle) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for i in 10:
		if battle.has_enemy():
			break
		events.append_array(battle.tick())
	return events


func _of(events: Array[Dictionary], type: String) -> Array[Dictionary]:
	return events.filter(func(e: Dictionary) -> bool: return e["type"] == type)


func _taps(battle: Battle, n: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for i in n:
		all.append_array(battle.tap())
	return all


func _ticks(battle: Battle, n: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for i in n:
		all.append_array(battle.tick())
	return all


func test_ullr_fires_every_10th_tap_for_triple_damage() -> void:
	_equip("ullr")
	var battle := _battle_at(15)
	assert_eq(_of(_taps(battle, 9), "ullr_hit").size(), 0)
	var arrows := _of(battle.tap(), "ullr_hit")
	assert_eq(arrows.size(), 1)
	assert_almost_eq(arrows[0]["amount"].to_float(), 3.0, 1e-9)
	assert_eq(_of(_taps(battle, 20), "ullr_hit").size(), 2)


func test_divine_ullr_fires_every_7th_tap() -> void:
	_equip("ullr", "divino")
	_equip("ullr", "saga", "bow")  # no se acumulan: cuenta el mejor
	assert_eq(_of(_taps(_battle_at(15), 14), "ullr_hit").size(), 2)


func test_no_saga_no_arrow() -> void:
	assert_eq(_of(_taps(_battle_at(15), 30), "ullr_hit").size(), 0)


func test_thor_carries_half_the_overkill_to_the_next_enemy() -> void:
	_equip("thor")
	state.upgrades["tap"] = 99  # 100 de daño contra 10 de vida: sobran 90
	var battle := _battle_at(1)
	battle.tap()
	var thor := _of(_spawn(battle), "thor_hit")
	assert_eq(thor.size(), 1)
	assert_almost_eq(thor[0]["amount"].to_float(), 45.0, 1e-9)
	# el thor_hit mató, pero su sobrante no encadena
	assert_eq(_of(_spawn(battle), "thor_hit").size(), 0)


func test_divine_thor_carries_all_the_overkill() -> void:
	_equip("thor", "divino")
	state.upgrades["tap"] = 99
	var battle := _battle_at(1)
	battle.tap()
	assert_almost_eq(_of(_spawn(battle), "thor_hit")[0]["amount"].to_float(), 90.0, 1e-9)


func test_ullr_arrow_after_a_killing_tap_feeds_thor() -> void:
	_equip("thor")
	_equip("ullr", "saga", "bow")
	state.upgrades["tap"] = 99
	var battle := _battle_at(30)  # vida enorme: los 9 primeros toques no matan
	_taps(battle, 9)
	battle.enemy_hp = BigNum.from_float(50.0)
	battle.tap()  # 100 mata (sobran 50) y la flecha de 300 se suma al sobrante: (50 + 300) × 50 %
	var thor := _of(_spawn(battle), "thor_hit")
	assert_almost_eq(thor[0]["amount"].to_float(), 175.0, 1e-6)


func test_skadi_freezes_after_combo_and_delays_enemy_attacks() -> void:
	var plain := _ticks(_battle_at(12), 39)
	assert_eq(_of(plain, "archer_hit").size(), 1)
	_equip("skadi")
	var battle := _battle_at(12)
	assert_eq(_of(_taps(battle, 20), "frozen").size(), 1)
	assert_true(battle.is_frozen)
	assert_eq(_of(_ticks(battle, 39), "archer_hit").size(), 0)
	assert_false(battle.is_frozen)


func test_skadi_immunity_after_a_freeze() -> void:
	_equip("skadi")
	var battle := _battle_at(12)
	_taps(battle, 20)
	_ticks(battle, 21)  # 20 congelado + 1
	assert_eq(_of(_taps(battle, 20), "frozen").size(), 0)
	_ticks(battle, 40)
	assert_eq(_of(_taps(battle, 20), "frozen").size(), 1)


func test_skadi_pauses_the_boss_bell() -> void:
	_equip("skadi")
	state.upgrades["tap"] = 1000000
	state.phase = 10
	state.max_phase_cycle = 10
	var battle := Battle.new(state, balance, rng)
	for i in 1000:
		if battle.is_boss and battle.has_enemy():
			break
		if battle.has_enemy():
			battle.tap()
		else:
			battle.tick()
	state.upgrades["tap"] = 0
	_taps(battle, 20)  # combo -> congelado 20 pasos
	var events := _ticks(battle, 99)
	assert_eq(_of(events, "bell").size(), 0)  # la campana llega en el paso 100, no en el 80
	assert_eq(_of(battle.tick(), "bell").size(), 1)


func test_thor_hit_that_kills_on_spawn_pays_and_drops_normally() -> void:
	_equip("thor")
	state.upgrades["tap"] = 999
	var battle := _battle_at(1)
	var gold_before := state.gold.to_float()
	battle.tap()  # mata y carga 500
	var events := _spawn(battle)
	assert_eq(_of(events, "thor_hit").size(), 1)
	assert_eq(_of(events, "enemy_killed").size(), 1)
	assert_eq(battle.enemy_index, 2)
	assert_gt(state.gold.to_float(), gold_before)


func test_freeze_and_immunity_reset_with_next_enemy() -> void:
	_equip("skadi")
	var battle := _battle_at(12)
	_taps(battle, 20)
	assert_true(battle.is_frozen)
	battle.enemy_hp = BigNum.from_float(0.5)
	battle.tap()  # mata
	_spawn(battle)
	assert_false(battle.is_frozen)
	assert_eq(_of(_taps(battle, 20), "frozen").size(), 1)  # sin inmunidad heredada
