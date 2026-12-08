extends GutTest
## Invocaciones: cuervos de Odín, lobo y Hambre de Fenrir.

var balance: Balance
var state: GameState
var rng: RandomNumberGenerator


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()
	state.upgrades = {"hp": 100000}
	rng = RandomNumberGenerator.new()
	rng.seed = 7


func _battle_at(phase: int) -> Battle:
	state.phase = phase
	state.max_phase_cycle = phase
	var battle := Battle.new(state, balance, rng)
	_ticks(battle, 5)
	return battle


func _ticks(battle: Battle, n: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for i in n:
		all.append_array(battle.tick())
	return all


func _of(events: Array[Dictionary], type: String) -> Array[Dictionary]:
	return events.filter(func(e: Dictionary) -> bool: return e["type"] == type)


func test_ravens_peck_8_times_for_2_5_taps_each() -> void:
	var battle := _battle_at(20)
	assert_eq(_of(battle.summon("ravens"), "summon").size(), 1)
	var pecks := _of(_ticks(battle, 40), "raven_hit")
	assert_eq(pecks.size(), 8)
	assert_almost_eq(pecks[0]["amount"].to_float(), 2.5, 1e-9)


func test_wolf_bites_12_times_for_1_5_autos_each() -> void:
	var battle := _battle_at(20)
	battle.summon("wolf")
	var bites := _of(_ticks(battle, 80), "wolf_bite")
	assert_eq(bites.size(), 12)
	assert_almost_eq(bites[0]["amount"].to_float(), 3.0, 1e-9)


func test_cooldown_blocks_a_second_summon() -> void:
	var battle := _battle_at(20)
	battle.summon("ravens")
	assert_true(battle.summon("ravens").is_empty())
	assert_almost_eq(battle.summon_cooldown("ravens"), 30.0, 1e-6)
	_ticks(battle, 300)
	assert_almost_eq(battle.summon_cooldown("ravens"), 0.0, 1e-6)
	assert_eq(battle.summon("ravens").size(), 1)


func test_skill_level_upgrade_raises_damage() -> void:
	state.upgrades["ravens"] = 2
	var battle := _battle_at(20)
	battle.summon("ravens")
	var pecks := _of(_ticks(battle, 4), "raven_hit")
	assert_almost_eq(pecks[0]["amount"].to_float(), 2.5 * 1.2, 1e-9)


func test_summons_dont_fill_combo() -> void:
	var battle := _battle_at(20)
	battle.summon("ravens")
	_ticks(battle, 20)
	assert_almost_eq(battle.combo, 0.0, 1e-9)


func test_summons_pause_during_spawn_and_carry_on() -> void:
	var battle := _battle_at(1)  # 10 de vida: un picotazo de 2,5 no basta, 4 sí
	battle.summon("ravens")
	var pecks := _of(_ticks(battle, 60), "raven_hit")
	assert_eq(pecks.size(), 8)  # siguen tras cada muerte, ninguno se pierde


func test_death_cancels_active_summons() -> void:
	state.upgrades = {}
	var battle := _battle_at(20)
	battle.summon("wolf")
	battle.archer_hp = BigNum.from_float(0.001)
	_ticks(battle, 30)  # el enemigo la mata
	assert_false(battle.summon_active("wolf"))
	assert_gt(battle.summon_cooldown("wolf"), 0.0)


func test_fenrir_doubles_wolf_and_heals() -> void:
	var item := Item.new()
	item.slot = "amulet"
	item.rarity = "saga"
	item.saga = "fenrir"
	state.equipped["amulet"] = item
	state.upgrades = {"auto": 99}  # mordisco de 151,5; vida máxima 50
	var battle := _battle_at(20)
	battle.archer_hp = BigNum.from_float(10.0)
	battle.summon("wolf")
	var events := _ticks(battle, 5)
	assert_eq(_of(events, "wolf_bite").size(), 1)
	# 20 % de 151,5 = 30,3, con tope 2 % de 50 = 1; más la regeneración de 5 pasos (0,25)
	assert_almost_eq(battle.archer_hp.to_float(), 11.25, 1e-6)


func test_fenrir_wolf_lasts_twice_as_long() -> void:
	var item := Item.new()
	item.slot = "amulet"
	item.rarity = "saga"
	item.saga = "fenrir"
	state.equipped["amulet"] = item
	var battle := _battle_at(20)
	battle.summon("wolf")
	assert_eq(_of(_ticks(battle, 200), "wolf_bite").size(), 24)


func test_divine_fenrir_lasts_longer_with_higher_cap() -> void:
	var item := Item.new()
	item.slot = "amulet"
	item.rarity = "divino"
	item.saga = "fenrir"
	state.equipped["amulet"] = item
	var battle := _battle_at(20)
	battle.summon("wolf")
	assert_eq(_of(_ticks(battle, 200), "wolf_bite").size(), 30)
	state.upgrades = {"auto": 99}
	battle = _battle_at(20)
	battle.archer_hp = BigNum.from_float(10.0)
	battle.summon("wolf")
	_ticks(battle, 5)
	assert_almost_eq(battle.archer_hp.to_float(), 11.75, 1e-6)  # tope 3 % de 50 + 0,25 regen


func test_summons_apply_boss_damage_and_charge_thor() -> void:
	var amulet := Item.new()
	amulet.slot = "amulet"
	amulet.rarity = "saga"
	amulet.saga = "thor"
	amulet.stats = {"boss_dmg": 100.0}
	state.equipped["amulet"] = amulet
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
	battle.summon("ravens")
	var pecks := _of(_ticks(battle, 2), "raven_hit")
	assert_almost_eq(pecks[0]["amount"].to_float(), 5.0, 1e-9)  # 2,5 × 2 contra el jefe
	battle.enemy_hp = BigNum.from_float(1.0)
	_ticks(battle, 2)  # el picotazo mata con 4 de sobra -> Thor guarda 2
	var thor := _of(_ticks(battle, 10), "thor_hit")
	assert_eq(thor.size(), 1)
	assert_almost_eq(thor[0]["amount"].to_float(), 2.0, 1e-9)
