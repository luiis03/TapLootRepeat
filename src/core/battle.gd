class_name Battle
extends RefCounted
## Combate en pasos fijos. No conoce la pantalla: cada llamada devuelve una lista de eventos
## ({"type": ..., ...}) que la presentación dibuja. Modifica el GameState (fase, oro, arco).
##
## Los tiempos se cuentan en pasos enteros (no en segundos) para que el resultado sea exacto
## y el mismo en el juego, en los tests y en el simulador.

enum Mode { SPAWNING, FIGHTING }

var archer_hp: BigNum
var enemy_hp := BigNum.new()
var enemy_max_hp := BigNum.new()
## Enemigos ya vencidos en la fase actual.
var enemy_index := 0
var enemies_total := 0
var is_boss := false
## Barra de combo de 0 a 1.
var combo := 0.0

var _state: GameState
var _balance: Balance
var _rng: RandomNumberGenerator
var _mode := Mode.SPAWNING
var _tick_s: float
var _spawn_ticks_left := 0
var _auto_ticks := 0
var _enemy_attack_ticks := 0
var _ticks_since_tap := 0
var _combo_taps := 0.0


func _init(state: GameState, balance: Balance, rng: RandomNumberGenerator) -> void:
	_state = state
	_balance = balance
	_rng = rng
	_tick_s = balance.param("tick_s")
	archer_hp = ArcherStats.max_hp(state, balance)
	_start_phase()


func has_enemy() -> bool:
	return _mode == Mode.FIGHTING


func tick() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_regenerate()
	_decay_combo()
	if _mode == Mode.SPAWNING:
		_spawn_ticks_left -= 1
		if _spawn_ticks_left <= 0:
			_spawn_enemy(events)
		return events
	_auto_ticks += 1
	if _auto_ticks >= _ticks("auto_interval_s"):
		_auto_ticks = 0
		var amount := ArcherStats.auto_damage(_state, _balance)
		events.append({"type": "auto_hit", "amount": amount})
		_damage_enemy(amount, events)
	if has_enemy():
		_enemy_turn(events)
	return events


func tap() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not has_enemy():
		return events
	_ticks_since_tap = 0
	var amount := ArcherStats.tap_damage(_state, _balance)
	events.append({"type": "tap_hit", "amount": amount})
	_combo_taps += 1.0
	_damage_enemy(amount, events)
	if has_enemy() and _combo_taps >= _balance.param("combo_taps"):
		_combo_taps = 0.0
		var strong := amount.mul(BigNum.from_float(_balance.param("combo_multiplier")))
		events.append({"type": "combo_hit", "amount": strong})
		_damage_enemy(strong, events)
	_update_combo()
	return events


## Segundos de un parámetro convertidos a pasos enteros.
func _ticks(key: String) -> int:
	return maxi(1, roundi(_balance.param(key) / _tick_s))


func _start_phase() -> void:
	enemy_index = 0
	enemies_total = _balance.enemies_in_phase(_state.phase)
	is_boss = false
	_begin_spawn()


func _begin_spawn() -> void:
	_mode = Mode.SPAWNING
	_spawn_ticks_left = _ticks("spawn_gap_s")


func _spawn_enemy(_events: Array[Dictionary]) -> void:
	_mode = Mode.FIGHTING
	_auto_ticks = 0
	_enemy_attack_ticks = 0
	enemy_max_hp = _balance.enemy_hp(_state.phase)
	enemy_hp = enemy_max_hp


func _enemy_turn(events: Array[Dictionary]) -> void:
	_enemy_attack_ticks += 1
	if _enemy_attack_ticks < _ticks("enemy_attack_interval_s"):
		return
	_enemy_attack_ticks = 0
	var amount := _balance.enemy_damage(_state.phase)
	events.append({"type": "archer_hit", "amount": amount})
	_damage_archer(amount, events)


func _damage_enemy(amount: BigNum, events: Array[Dictionary]) -> void:
	enemy_hp = enemy_hp.sub(amount)
	if not enemy_hp.is_greater_than(BigNum.new()):
		enemy_hp = BigNum.new()
		_on_enemy_killed(events)


func _damage_archer(amount: BigNum, events: Array[Dictionary]) -> void:
	archer_hp = archer_hp.sub(amount)
	if not archer_hp.is_greater_than(BigNum.new()):
		_on_death(events)


func _on_enemy_killed(events: Array[Dictionary]) -> void:
	var phase := _state.phase
	var gold := _balance.boss_gold(phase) if is_boss else _balance.enemy_gold(phase)
	gold = gold.mul(BigNum.from_float(ArcherStats.gold_mult(_state, _balance)))
	_state.gold = _state.gold.add(gold)
	events.append({"type": "enemy_killed", "gold": gold})
	var pct := Loot.roll(_balance, _rng, phase, is_boss)
	if pct >= 0.0:
		var equipped := pct > _state.bow_pct
		if equipped:
			_state.bow_pct = pct
		events.append({"type": "loot", "pct": pct, "equipped": equipped})
	enemy_index += 1
	if enemy_index >= enemies_total:
		_advance_phase(events)
	else:
		_begin_spawn()


func _advance_phase(events: Array[Dictionary]) -> void:
	_state.phase += 1
	_state.max_phase_cycle = maxi(_state.max_phase_cycle, _state.phase)
	_state.best_phase = maxi(_state.best_phase, _state.phase)
	events.append({"type": "phase_cleared", "phase": _state.phase})
	_start_phase()


func _on_death(events: Array[Dictionary]) -> void:
	var back := int(_balance.param("death_phases_back"))
	_state.phase = maxi(_balance.zone_start(_state.phase), _state.phase - back)
	events.append({"type": "death", "phase": _state.phase})
	archer_hp = ArcherStats.max_hp(_state, _balance)
	_combo_taps = 0.0
	_update_combo()
	_start_phase()


func _regenerate() -> void:
	var max_hp := ArcherStats.max_hp(_state, _balance)
	var regen := max_hp.mul(BigNum.from_float(_balance.param("regen_pct_per_s") / 100.0 * _tick_s))
	archer_hp = archer_hp.add(regen)
	if archer_hp.is_greater_than(max_hp):
		archer_hp = max_hp


func _decay_combo() -> void:
	_ticks_since_tap += 1
	if _ticks_since_tap > _ticks("combo_decay_delay_s"):
		_combo_taps = maxf(0.0, _combo_taps - _balance.param("combo_decay_per_s") * _tick_s)
		_update_combo()


func _update_combo() -> void:
	combo = clampf(_combo_taps / _balance.param("combo_taps"), 0.0, 1.0)
