extends GutTest
## Atributos del equipo en combate (hito 2).

var balance: Balance
var state: GameState
var rng: RandomNumberGenerator


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()
	state.rng_seed = 42
	state.upgrades = {"hp": 100000}  # que la arquera no muera durante la medida
	rng = RandomNumberGenerator.new()
	rng.seed = 7


func _equip(slot: String, stats: Dictionary, level := 1) -> void:
	var item := Item.new()
	item.slot = slot
	item.rarity = "tosco"
	item.level = level
	item.stats = stats
	state.equipped[slot] = item


func _battle_at(phase: int) -> Battle:
	state.phase = phase
	state.max_phase_cycle = phase
	var battle := Battle.new(state, balance, rng)
	for i in 10:
		if battle.has_enemy():
			break
		battle.tick()
	return battle


func _count(events: Array[Dictionary], type: String) -> int:
	return events.filter(func(e: Dictionary) -> bool: return e["type"] == type).size()


func _ticks(battle: Battle, n: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for i in n:
		all.append_array(battle.tick())
	return all


func test_crit_multiplies_taps_about_half_the_time() -> void:
	_equip("bow", {"crit_chance": 30.0})
	_equip("hood", {"crit_chance": 30.0, "crit_dmg": 50.0})  # tope 50 %, ×2
	var battle := _battle_at(15)
	var crits := 0
	for i in 400:
		var hit: Dictionary = battle.tap()[0]
		var amount: float = hit["amount"].to_float()
		if hit["crit"]:
			crits += 1
			assert_almost_eq(amount, 2.0, 1e-9)
		else:
			assert_almost_eq(amount, 1.0, 1e-9)
	assert_between(crits, 160, 240)


func test_attack_speed_100_doubles_auto_attacks() -> void:
	var slow := _count(_ticks(_battle_at(12), 100), "auto_hit")
	_equip("boots", {"atk_speed": 100.0})
	var fast := _count(_ticks(_battle_at(12), 100), "auto_hit")
	assert_eq(slow, 10)
	assert_eq(fast, 20)


func test_dodge_avoids_some_hits() -> void:
	_equip("cape", {"dodge": 20.0})
	_equip("boots", {"dodge": 20.0})
	var events := _ticks(_battle_at(12), 4000)
	var dodged := _count(events, "dodged")
	var hit := _count(events, "archer_hit")
	assert_between(float(dodged) / (dodged + hit), 0.3, 0.5)


func test_armor_reduces_enemy_hits() -> void:
	_equip("cape", {"armor": 25.0}, 12)  # a = 0.25 -> reducción 20 %
	var events := _ticks(_battle_at(12), 25)
	var hits := events.filter(func(e: Dictionary) -> bool: return e["type"] == "archer_hit")
	var expected := balance.enemy_damage(12).to_float() * 0.8
	assert_almost_eq(hits[0]["amount"].to_float(), expected, expected * 1e-9)


func test_boss_damage_only_against_bosses() -> void:
	_equip("amulet", {"boss_dmg": 50.0})
	state.upgrades["tap"] = 1000000
	var battle := _battle_at(10)
	var tap := ArcherStats.tap_damage(state, balance).to_float()
	assert_almost_eq(battle.tap()[0]["amount"].to_float(), tap, 1e-6)
	for i in 1000:
		if battle.is_boss and battle.has_enemy():
			break
		if battle.has_enemy():
			battle.tap()
		else:
			battle.tick()
	assert_true(battle.is_boss)
	assert_almost_eq(battle.tap()[0]["amount"].to_float(), tap * 1.5, 1e-3)


func test_leech_heals_from_damage_dealt() -> void:
	_equip("cape", {"leech": 10.0})
	state.upgrades = {"hp": 0, "tap": 99}
	var battle := _battle_at(12)
	battle.archer_hp = BigNum.from_float(10.0)
	battle.tap()  # 100 de daño -> cura 10, con tope 0,5 % de 50 = 0,25
	assert_almost_eq(battle.archer_hp.to_float(), 10.25, 1e-9)


func test_regen_from_gear() -> void:
	_equip("hood", {"regen": 2.0})
	state.upgrades = {"hp": 0}
	var battle := _battle_at(1)
	battle.archer_hp = BigNum.from_float(10.0)
	battle.tick()  # (1 + 2) % de 50 por segundo -> 0,15 por paso
	assert_almost_eq(battle.archer_hp.to_float(), 10.15, 1e-9)


func test_fractional_attack_speed_counts() -> void:
	_equip("boots", {"atk_speed": 2.5})
	# 10 ataques cada 1000 pasos sin velocidad; con +2,5 % salen 1025 periodos de 10 pasos
	assert_eq(_count(_ticks(_battle_at(12), 1000), "auto_hit"), 102)
