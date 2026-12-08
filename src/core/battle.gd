class_name Battle
extends RefCounted
## Combate en pasos fijos. No conoce la pantalla: cada llamada devuelve una lista de eventos
## ({"type": ..., ...}) que la presentación dibuja. Modifica el GameState (fase, oro, equipo).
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
var fury_level := 0
## Segundos que quedan de aviso de campana; -1 si no hay aviso.
var bell_time_left: float:
	get:
		return _warning_ticks * _tick_s if _warning_ticks > 0 else -1.0
## El enemigo está congelado (Aliento de Skadi): ni ataca ni avanza la campana.
var is_frozen: bool:
	get:
		return _frozen_ticks > 0
## Sitio de la runa de punto débil activa (0 cabeza, 1 pecho, 2 piernas); -1 si no hay.
var weak_point := -1
## Aviso de espinas: el jefe se va a proteger.
var thorns_warning: bool:
	get:
		return _thorns_warn > 0
## Espinas activas: tocar daña a la arquera.
var thorns_active: bool:
	get:
		return _thorns_left > 0
## El jefe ha pasado a su segunda fase (se cura).
var boss_second_phase := false
## id del jefe de la zona ("" si no es jefe).
var boss_id: String:
	get:
		return str(_mech.get("boss", "")) if is_boss else ""
## Segundos que le quedan al espíritu protector para volver a estar listo.
var shield_cooldown: float:
	get:
		return _shield_ticks * _tick_s

## Modo granja (progreso sin conexión): repite la fase sin jefe ni avance.
var farm := false

var _state: GameState
var _balance: Balance
var _rng: RandomNumberGenerator
## Críticos y esquivas: generador aparte para que el número de toques no cambie el loot.
var _crit_rng: RandomNumberGenerator
var _mode := Mode.SPAWNING
var _tick_s: float
var _spawn_ticks_left := 0
## Progreso del ataque automático en diezmilésimas de paso (la velocidad de ataque suma más).
var _auto_progress := 0
## Curación por robo de vida ya hecha en este paso (tiene tope).
var _leech_this_tick := 0.0
var _enemy_attack_ticks := 0
var _ticks_since_tap := 0
var _combo_taps := 0.0
var _boss_ticks := 0
var _bell_ticks := 0
var _warning_ticks := 0
var _shield_ticks := 0
var _shield_up := false
## Fila de zones.csv del jefe actual: qué mecánicas usa.
var _mech := {}
var _weak_ticks := 0
var _weak_left := 0
var _thorns_ticks := 0
var _thorns_warn := 0
var _thorns_left := 0

## Flecha de Ullr: toques que han acertado desde la última flecha.
var _ullr_count := 0
## Ira de Thor: daño guardado para el siguiente enemigo.
var _thor_carry := BigNum.new()
## Aliento de Skadi: pasos de congelación que quedan y de inmunidad al hielo después.
var _frozen_ticks := 0
var _ice_immune_ticks := 0
## Invocaciones: recarga (pasos), golpes o pasos que quedan y temporizador del siguiente golpe.
var _summon_cd := {"ravens": 0, "wolf": 0}
var _ravens_left := 0
var _ravens_timer := 0
var _wolf_left := 0
var _wolf_timer := 0


func _init(state: GameState, balance: Balance, rng: RandomNumberGenerator) -> void:
	_state = state
	_balance = balance
	_rng = rng
	_crit_rng = state.rng("crit")
	_tick_s = balance.param("tick_s")
	archer_hp = ArcherStats.max_hp(state, balance)
	_start_phase()


func has_enemy() -> bool:
	return _mode == Mode.FIGHTING


func tick() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_leech_this_tick = 0.0
	_regenerate()
	_decay_combo()
	_shield_ticks = maxi(0, _shield_ticks - 1)
	for kind: String in _summon_cd:
		_summon_cd[kind] = maxi(0, _summon_cd[kind] - 1)
	if _mode == Mode.SPAWNING:
		_spawn_ticks_left -= 1
		if _spawn_ticks_left <= 0:
			_spawn_enemy(events)
		return events
	_auto_progress += 10000 + roundi(ArcherStats.stat(_state, _balance, "atk_speed") * 100.0)
	var period := _ticks("auto_interval_s") * 10000
	if _auto_progress >= period:
		_auto_progress -= period
		_strike("auto_hit", ArcherStats.auto_damage(_state, _balance), events)
	_summons_turn(events)
	if has_enemy() and is_boss:
		_boss_turn(events)
	if has_enemy() and _frozen_ticks == 0:
		_enemy_turn(events)
	_tick_freeze()
	return events


## `spot`: sitio del jefe donde cayó el toque (0–2) o -1. Solo cuenta si ahí hay runa.
func tap(spot := -1) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not has_enemy():
		return events
	if _thorns_left > 0:
		var max_hp := ArcherStats.max_hp(_state, _balance)
		var hurt := max_hp.mul(BigNum.from_float(_balance.param("thorns_reflect_pct") / 100.0))
		events.append({"type": "thorns_hit", "amount": hurt})
		_damage_archer(hurt, events)
		return events
	_ticks_since_tap = 0
	var base := ArcherStats.tap_damage(_state, _balance)
	var tap_base := base
	if spot >= 0 and spot == weak_point:
		weak_point = -1
		_weak_left = 0
		tap_base = base.mul(BigNum.from_float(_balance.param("weak_mult")))
		events.append({"type": "weak_hit", "spot": spot})
	_combo_taps += 1.0
	var hit := _strike("tap_hit", tap_base, events)
	_ullr(hit, events)
	if has_enemy() and _combo_taps >= _balance.param("combo_taps"):
		_combo_taps = 0.0
		var strong := base.mul(BigNum.from_float(_balance.param("combo_multiplier")))
		_strike("combo_hit", strong, events)
		_skadi(events)
	_update_combo()
	return events


## Espíritu protector: dentro del aviso de campana bloquea el golpe; fuera, se gasta.
## Mientras recarga no hace nada.
func activate_shield() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _shield_ticks > 0:
		return events
	_shield_ticks = _ticks("shield_cooldown_s")
	_shield_up = _warning_ticks > 0
	events.append({"type": "shield", "ok": _shield_up})
	return events


## Invoca un espíritu ("ravens" o "wolf"). No hace nada si recarga o ya está activo.
## Se puede invocar durante la pausa entre enemigos: empieza a actuar al aparecer el siguiente.
func summon(kind: String) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not _summon_cd.has(kind) or _summon_cd[kind] > 0 or summon_active(kind):
		return events
	_summon_cd[kind] = _ticks(kind + "_cooldown_s")
	if kind == "ravens":
		_ravens_left = int(_balance.param("ravens_hits"))
		_ravens_timer = 0
	else:
		var tier := ArcherStats.saga_tier(_state, "fenrir")
		var mult := 1.0
		if tier > 0:
			mult = _balance.param(
				"fenrir_duration_mult_divine" if tier == 2 else "fenrir_duration_mult"
			)
		_wolf_left = roundi(_ticks("wolf_duration_s") * mult)
		_wolf_timer = 0
	events.append({"type": "summon", "kind": kind})
	return events


func summon_active(kind: String) -> bool:
	return _ravens_left > 0 if kind == "ravens" else _wolf_left > 0


## Segundos que le quedan a la invocación para volver a estar lista.
func summon_cooldown(kind: String) -> float:
	return int(_summon_cd.get(kind, 0)) * _tick_s


## Segundos de un parámetro convertidos a pasos enteros.
func _ticks(key: String) -> int:
	return maxi(1, roundi(_balance.param(key) / _tick_s))


func _start_phase() -> void:
	enemy_index = 0
	enemies_total = _balance.enemies_in_phase(_state.phase)
	is_boss = false
	_reset_boss()
	_begin_spawn()


func _reset_boss() -> void:
	_boss_ticks = 0
	_bell_ticks = 0
	_warning_ticks = 0
	_shield_up = false
	fury_level = 0
	_mech = _balance.zone(_state.phase) if is_boss else {}
	weak_point = -1
	_weak_ticks = 0
	_weak_left = 0
	_thorns_ticks = 0
	_thorns_warn = 0
	_thorns_left = 0
	boss_second_phase = false


func _begin_spawn() -> void:
	_mode = Mode.SPAWNING
	_spawn_ticks_left = _ticks("spawn_gap_s")


func _spawn_enemy(events: Array[Dictionary]) -> void:
	_mode = Mode.FIGHTING
	_enemy_attack_ticks = 0
	if is_boss:
		_reset_boss()
		enemy_max_hp = _balance.boss_hp(_state.phase)
		events.append({"type": "boss_spawned"})
	else:
		enemy_max_hp = _balance.enemy_hp(_state.phase)
	enemy_hp = enemy_max_hp
	_frozen_ticks = 0
	_ice_immune_ticks = 0
	if _thor_carry.is_greater_than(BigNum.new()):
		var carry := _thor_carry
		_thor_carry = BigNum.new()
		events.append({"type": "thor_hit", "amount": carry})
		_damage_enemy(carry, events, true)


## Furia y las mecánicas de la zona: campana, puntos débiles, espinas y curación.
func _boss_turn(events: Array[Dictionary]) -> void:
	_boss_ticks += 1
	var fury_start := _ticks("fury_start_s")
	if _boss_ticks >= fury_start:
		var level := 1 + (_boss_ticks - fury_start) / _ticks("fury_step_s")
		if level != fury_level:
			fury_level = level
			events.append({"type": "fury", "level": level})
	if _frozen_ticks == 0:  # congelado: ni runas, ni espinas, ni curación
		if _mech.get("weak", false):
			_weak_turn(events)
		if _mech.get("thorns", false):
			_thorns_turn(events)
		if _mech.get("heal", false):
			_heal_turn(events)
	if _mech.get("bell", false):
		_bell_turn(events)


## Runa de punto débil: aparece cada cierto tiempo en un sitio al azar y dura un poco.
func _weak_turn(events: Array[Dictionary]) -> void:
	if _weak_left > 0:
		_weak_left -= 1
		if _weak_left == 0:
			weak_point = -1
		return
	_weak_ticks += 1
	if _weak_ticks >= _ticks("weak_every_s"):
		_weak_ticks = 0
		weak_point = _crit_rng.randi_range(0, 2)
		_weak_left = _ticks("weak_duration_s")
		events.append({"type": "weak_point", "spot": weak_point})


## Espinas: aviso, y luego unos segundos en los que tocar daña a la arquera.
func _thorns_turn(events: Array[Dictionary]) -> void:
	if _thorns_left > 0:
		_thorns_left -= 1
		if _thorns_left == 0:
			events.append({"type": "thorns_end"})
		return
	if _thorns_warn > 0:
		_thorns_warn -= 1
		if _thorns_warn == 0:
			_thorns_left = _ticks("thorns_duration_s")
			events.append({"type": "thorns"})
		return
	_thorns_ticks += 1
	if _thorns_ticks >= _ticks("thorns_every_s"):
		_thorns_ticks = 0
		_thorns_warn = _ticks("thorns_warning_s")
		events.append({"type": "thorns_warning"})


## Segunda fase: al bajar de cierto % de vida, el jefe empieza a curarse cada paso.
func _heal_turn(events: Array[Dictionary]) -> void:
	if not boss_second_phase:
		var limit := enemy_max_hp.mul(
			BigNum.from_float(_balance.param("heal_phase_at_pct") / 100.0)
		)
		if enemy_hp.is_greater_than(limit):
			return
		boss_second_phase = true
		events.append({"type": "boss_phase"})
	var pct := _balance.param("boss_heal_pct_per_s") / 100.0 * _tick_s
	enemy_hp = enemy_hp.add(enemy_max_hp.mul(BigNum.from_float(pct)))
	if enemy_hp.is_greater_than(enemy_max_hp):
		enemy_hp = enemy_max_hp


## Campana: aviso y golpe fuerte que bloquea el espíritu protector.
func _bell_turn(events: Array[Dictionary]) -> void:
	if _warning_ticks > 0:
		_warning_ticks -= 1
		if _warning_ticks == 0:
			_resolve_bell(events)
	if _frozen_ticks > 0:  # congelado: no empieza una campana nueva (la ya anunciada sigue)
		return
	_bell_ticks += 1
	if _bell_ticks >= _ticks("bell_interval_s"):
		_bell_ticks = 0
		_warning_ticks = _ticks("bell_warning_s")
		_shield_up = false
		events.append({"type": "bell"})


func _resolve_bell(events: Array[Dictionary]) -> void:
	if _shield_up:
		_shield_up = false
		events.append({"type": "blocked"})
		return
	var max_hp := ArcherStats.max_hp(_state, _balance)
	var amount := max_hp.mul(BigNum.from_float(_balance.param("bell_hit_pct") / 100.0))
	events.append({"type": "bell_hit", "amount": amount})
	_damage_archer(amount, events)


func _enemy_turn(events: Array[Dictionary]) -> void:
	_enemy_attack_ticks += 1
	var interval := _balance.param("enemy_attack_interval_s")
	interval *= pow(_balance.param("fury_interval_mult"), fury_level)
	if _enemy_attack_ticks < maxi(1, roundi(interval / _tick_s)):
		return
	_enemy_attack_ticks = 0
	if _crit_rng.randf() < ArcherStats.stat(_state, _balance, "dodge") / 100.0:
		events.append({"type": "dodged"})
		return
	var mult := 1.0 - ArcherStats.armor_reduction(_state, _balance, _state.phase)
	if fury_level > 0:
		mult *= pow(_balance.param("fury_damage_mult"), fury_level)
	var amount := _balance.enemy_damage(_state.phase).mul(BigNum.from_float(mult))
	events.append({"type": "archer_hit", "amount": amount})
	_damage_archer(amount, events)


## Golpe de la arquera: crítico, daño a jefes y robo de vida. Devuelve el daño final.
func _strike(type: String, base: BigNum, events: Array[Dictionary]) -> BigNum:
	var mult := 1.0
	var crit := _crit_rng.randf() < ArcherStats.stat(_state, _balance, "crit_chance") / 100.0
	if crit:
		mult *= ArcherStats.crit_mult(_state, _balance)
	if is_boss:
		mult *= 1.0 + ArcherStats.stat(_state, _balance, "boss_dmg") / 100.0
	var amount := base.mul(BigNum.from_float(mult)) if mult != 1.0 else base
	events.append({"type": type, "amount": amount, "crit": crit})
	_leech(amount)
	_damage_enemy(amount, events)
	return amount


## Cuervos (escalan con el toque) y lobo (con el automático). Solo actúan con enemigo delante;
## en la pausa entre enemigos se quedan en espera. No hacen crítico ni llenan el combo.
func _summons_turn(events: Array[Dictionary]) -> void:
	if _ravens_left > 0 and has_enemy():
		_ravens_timer += 1
		if _ravens_timer >= _ticks("ravens_hit_every_s"):
			_ravens_timer = 0
			_ravens_left -= 1
			var base := ArcherStats.tap_damage(_state, _balance)
			_summon_hit("raven_hit", base, "ravens", "ravens_tap_mult", events)
	if _wolf_left > 0 and has_enemy():
		_wolf_left -= 1
		_wolf_timer += 1
		if _wolf_timer >= _ticks("wolf_bite_every_s"):
			_wolf_timer = 0
			var base := ArcherStats.auto_damage(_state, _balance)
			var dealt := _summon_hit("wolf_bite", base, "wolf", "wolf_auto_mult", events)
			_fenrir_heal(dealt)


## Golpe de invocación: × multiplicador × nivel de habilidad × daño a jefes. Devuelve el daño
## que de verdad entra (sin el sobrante).
func _summon_hit(
	type: String, base: BigNum, kind: String, mult_key: String, events: Array[Dictionary]
) -> BigNum:
	var mult := _balance.param(mult_key) * (1.0 + _balance.upgrade_bonus(kind, _state.level(kind)))
	if is_boss:
		mult *= 1.0 + ArcherStats.stat(_state, _balance, "boss_dmg") / 100.0
	var amount := base.mul(BigNum.from_float(mult))
	var dealt := enemy_hp if amount.is_greater_than(enemy_hp) else amount
	events.append({"type": type, "amount": amount})
	_damage_enemy(amount, events)
	return dealt


## Hambre de Fenrir: cada mordisco cura un % de su daño efectivo, con tope por mordisco.
func _fenrir_heal(dealt: BigNum) -> void:
	var tier := ArcherStats.saga_tier(_state, "fenrir")
	if tier == 0:
		return
	var divine := tier == 2
	var max_hp := ArcherStats.max_hp(_state, _balance)
	var pct := _balance.param("fenrir_heal_pct_divine" if divine else "fenrir_heal_pct")
	var cap_pct := _balance.param("fenrir_heal_cap_pct_divine" if divine else "fenrir_heal_cap_pct")
	var heal := dealt.mul(BigNum.from_float(pct / 100.0))
	var cap := max_hp.mul(BigNum.from_float(cap_pct / 100.0))
	archer_hp = archer_hp.add(cap if heal.is_greater_than(cap) else heal)
	if archer_hp.is_greater_than(max_hp):
		archer_hp = max_hp


## Flecha de Ullr: cada N toques que aciertan, una flecha de 3 × el daño final del toque.
## Si el toque ya mató, la flecha se suma al sobrante que recoge Thor.
func _ullr(hit: BigNum, events: Array[Dictionary]) -> void:
	var tier := ArcherStats.saga_tier(_state, "ullr")
	if tier == 0:
		return
	_ullr_count += 1
	if _ullr_count < int(_balance.param("ullr_every_divine" if tier == 2 else "ullr_every")):
		return
	_ullr_count = 0
	var arrow := hit.mul(BigNum.from_float(_balance.param("ullr_mult")))
	if has_enemy():
		events.append({"type": "ullr_hit", "amount": arrow})
		_damage_enemy(arrow, events)
	else:
		_thor_charge(arrow, true)


## Ira de Thor: guarda un % del daño sobrante para el siguiente enemigo. Cada muerte sustituye
## la carga anterior; `add` la suma (flecha de Ullr del mismo toque).
func _thor_charge(excess: BigNum, add := false) -> void:
	var tier := ArcherStats.saga_tier(_state, "thor")
	if tier == 0:
		return
	var pct := _balance.param("thor_carry_pct_divine" if tier == 2 else "thor_carry_pct")
	var carry := excess.mul(BigNum.from_float(pct / 100.0))
	_thor_carry = _thor_carry.add(carry) if add else carry


## Aliento de Skadi: el golpe de combo congela al enemigo, salvo si sigue inmune al hielo.
func _skadi(events: Array[Dictionary]) -> void:
	var tier := ArcherStats.saga_tier(_state, "skadi")
	if tier == 0 or not has_enemy() or _frozen_ticks > 0 or _ice_immune_ticks > 0:
		return
	_frozen_ticks = _ticks("skadi_freeze_s_divine" if tier == 2 else "skadi_freeze_s")
	events.append({"type": "frozen", "ticks": _frozen_ticks})


func _tick_freeze() -> void:
	if _frozen_ticks > 0:
		_frozen_ticks -= 1
		if _frozen_ticks == 0:
			_ice_immune_ticks = _ticks("skadi_immune_s")
	elif _ice_immune_ticks > 0:
		_ice_immune_ticks -= 1


## Cura un % del daño que de verdad entra (no el sobrante), con tope por paso.
func _leech(amount: BigNum) -> void:
	var pct := ArcherStats.stat(_state, _balance, "leech")
	if pct <= 0.0:
		return
	var max_hp := ArcherStats.max_hp(_state, _balance)
	var dealt := enemy_hp if amount.is_greater_than(enemy_hp) else amount
	var cap := max_hp.mul(BigNum.from_float(_balance.param("leech_cap_pct_per_tick") / 100.0))
	var room := cap.sub(BigNum.from_float(_leech_this_tick))
	var heal := dealt.mul(BigNum.from_float(pct / 100.0))
	if heal.is_greater_than(room):
		heal = room
	if not heal.is_greater_than(BigNum.new()):
		return
	_leech_this_tick += heal.to_float()
	archer_hp = archer_hp.add(heal)
	if archer_hp.is_greater_than(max_hp):
		archer_hp = max_hp


## `from_thor`: el golpe de Thor no encadena, su sobrante se pierde.
func _damage_enemy(amount: BigNum, events: Array[Dictionary], from_thor := false) -> void:
	var before := enemy_hp
	enemy_hp = enemy_hp.sub(amount)
	if not enemy_hp.is_greater_than(BigNum.new()):
		enemy_hp = BigNum.new()
		if not from_thor:
			_thor_charge(amount.sub(before))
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
	if is_boss and _balance.is_act_boss_phase(phase):
		events.append({"type": "act_cleared"})
	var items: Array[Item] = []
	if is_boss:
		items = Loot.roll_boss(_balance, _rng, _state)
	else:
		var find := ArcherStats.stat(_state, _balance, "find_pct")
		var item := Loot.roll_enemy(_balance, _rng, phase, find, _state.hall)
		if item != null:
			items.append(item)
	for item in items:
		var result := Inventory.receive(_state, _balance, item)
		events.append({"type": "loot", "item": item, "result": result})
	enemy_index += 1
	if farm and enemy_index >= enemies_total:
		_start_phase()
		return
	if is_boss or (enemy_index >= enemies_total and not _balance.is_boss_phase(phase)):
		_advance_phase(events)
	else:
		is_boss = enemy_index >= enemies_total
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
	_ullr_count = 0
	_thor_carry = BigNum.new()
	_ravens_left = 0
	_wolf_left = 0
	_combo_taps = 0.0
	_update_combo()
	_start_phase()


func _regenerate() -> void:
	var max_hp := ArcherStats.max_hp(_state, _balance)
	var pct := _balance.param("regen_pct_per_s") + ArcherStats.stat(_state, _balance, "regen")
	var regen := max_hp.mul(BigNum.from_float(pct / 100.0 * _tick_s))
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
