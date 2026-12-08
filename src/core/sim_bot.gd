class_name SimBot
extends RefCounted
## Jugador automático para el simulador de equilibrio. Juega con el mismo núcleo que el juego:
## toca a un ritmo fijo, acierta runas con cierta probabilidad, responde a la campana, no toca
## con espinas, invoca en cuanto puede, compra la mejora más barata, equipa lo que mejora y hace
## la Siega cuando lleva un rato sin subir su récord del ciclo.

## Toques por segundo.
var taps_per_s := 5.0
## Probabilidad de acertar una runa de punto débil cuando hay una.
var weak_hit_chance := 0.7
## Segundos sin subir el récord del ciclo antes de hacer la Siega.
var harvest_after_s := 600.0
## Hitos: {"t": segundos, "type": "boss"/"act"/"harvest", "phase": int, ...}.
var log: Array[Dictionary] = []
var deaths := 0
var seconds: float:
	get:
		return _ticks * _tick_s

var state: GameState
var battle: Battle
var _balance: Balance
var _tick_s: float
var _ticks := 0
var _tap_debt := 0.0
var _last_record_tick := 0
var _record := 1
var _decide := RandomNumberGenerator.new()


func _init(balance: Balance, seed_value: int) -> void:
	_balance = balance
	_tick_s = balance.param("tick_s")
	state = GameState.new()
	state.rng_seed = seed_value
	state.auto_scrap = 0
	_decide.seed = hash("bot:%d" % seed_value)
	_new_battle()


## Juega `total_s` segundos más.
func run(total_s: float) -> void:
	var end := _ticks + roundi(total_s / _tick_s)
	while _ticks < end:
		step()


## Un paso de 0,1 s: decisiones del jugador y luego el combate.
func step() -> void:
	_ticks += 1
	_tap_debt += taps_per_s * _tick_s
	while _tap_debt >= 1.0:
		_tap_debt -= 1.0
		if battle.has_enemy() and not battle.thorns_active and not battle.thorns_warning:
			var spot := -1
			if battle.weak_point >= 0 and _decide.randf() < weak_hit_chance:
				spot = battle.weak_point
			_read(battle.tap(spot))
	if battle.bell_time_left > 0.0:
		_read(battle.activate_shield())
	for kind in ["ravens", "wolf"]:
		_read(battle.summon(kind))
	_read(battle.tick())
	if _ticks % 10 == 0:
		_shop()


func _read(events: Array[Dictionary]) -> void:
	for e in events:
		match e["type"]:
			"phase_cleared":
				var cleared: int = e["phase"] - 1
				if _balance.is_boss_phase(cleared):
					log.append({"t": seconds, "type": "boss", "phase": cleared})
			"act_cleared":
				log.append({"t": seconds, "type": "act", "phase": state.phase})
			"death":
				deaths += 1


## Compras, equipo y Siega (una vez por segundo).
func _shop() -> void:
	if state.max_phase_cycle > _record:
		_record = state.max_phase_cycle
		_last_record_tick = _ticks
	while _buy_cheapest():
		pass
	var changed := true
	while changed:
		changed = false
		for i in state.inventory.size():
			if Inventory.compare(state, _balance, state.inventory[i]) > 0:
				Inventory.equip(state, i)
				changed = true
				break
	var stuck := (_ticks - _last_record_tick) * _tick_s >= harvest_after_s
	if stuck and Economy.can_harvest(state):
		var phase := state.max_phase_cycle
		var seeds := Economy.harvest(state, _balance)
		log.append({"t": seconds, "type": "harvest", "phase": phase, "seeds": seeds})
		while _buy_talent():
			pass
		_last_record_tick = _ticks
		_record = 1
		_new_battle()


func _buy_cheapest() -> bool:
	var best := ""
	var best_cost: BigNum = null
	for id in _balance.upgrade_ids():
		var cost := _balance.upgrade_cost(id, state.level(id))
		if best_cost == null or cost.is_less_than(best_cost):
			best = id
			best_cost = cost
	return best != "" and Economy.buy_upgrade(state, _balance, best)


## Sube el talento de menor nivel (reparte las Semillas).
func _buy_talent() -> bool:
	var ids := _balance.talent_ids()
	ids.sort_custom(func(a: String, b: String) -> bool: return state.talent(a) < state.talent(b))
	for id in ids:
		if Economy.buy_talent(state, _balance, id):
			return true
	return false


func _new_battle() -> void:
	battle = Battle.new(state, _balance, state.rng("loot"))
