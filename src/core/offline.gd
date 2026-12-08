class_name Offline
## Progreso sin conexión (GDD §3): la arquera repite la fase más alta que supera con seguridad.
## Gana oro y algo de botín; no avanza, no muere y no lucha contra jefes.
##
## En vez de simular horas enteras (demasiados pasos al abrir en un móvil), juega una muestra
## corta con el mismo combate en modo granja y la escala al tiempo ausente.

## Distancias (en fases) que se prueban por debajo de la más alta superada.
const TRIES := [0, 1, 2, 4, 8, 16]


## Segundos de ausencia que cuentan: con tope, y 0 si son pocos o el reloj fue hacia atrás.
static func elapsed(state: GameState, balance: Balance, now: int) -> int:
	if state.last_seen <= 0:
		return 0
	var seconds := now - state.last_seen
	if seconds < int(balance.param("offline_min_s")):
		return 0
	return mini(seconds, int(balance.param("offline_cap_h") * 3600.0))


## Muestra de granja en la fase más alta segura: {"phase", "gold" (BigNum), "kills"} por
## muestra de `offline_sample_s` segundos. Vacío si ninguna fase probada es segura.
static func farm(state: GameState, balance: Balance) -> Dictionary:
	var top := maxi(1, state.max_phase_cycle - 1)
	var tried := {}
	for back: int in TRIES:
		var phase := maxi(1, top - back)
		if tried.has(phase):
			continue
		tried[phase] = true
		var sample := _sample(state, balance, phase)
		if not sample.is_empty():
			return sample
	return {}


## Aplica la ausencia: suma el oro y reparte los objetos por el inventario (con su desguace
## automático). Devuelve {"seconds", "phase", "gold", "items": Array[Item]}; vacío si no hay
## nada que dar.
static func apply(state: GameState, balance: Balance, seconds: int) -> Dictionary:
	if seconds <= 0:
		return {}
	var sample := farm(state, balance)
	if sample.is_empty():
		return {}
	var scale := float(seconds) / balance.param("offline_sample_s")
	var gold: BigNum = sample["gold"].mul(BigNum.from_float(scale))
	state.gold = state.gold.add(gold)
	var phase: int = sample["phase"]
	var find := ArcherStats.stat(state, balance, "find_pct")
	var expected: float = (
		sample["kills"]
		* scale
		* Loot.drop_chance(balance, find)
		* balance.param("offline_loot_factor")
	)
	var count := mini(int(expected), int(balance.param("offline_loot_cap")))
	var rng := state.rng("loot")
	var items: Array[Item] = []
	for i in count:
		var rarity: String = Loot.roll_rarity(balance, rng, phase, false)
		var item := Loot.make_item(balance, rng, rarity, phase, "", state.hall)
		Inventory.receive(state, balance, item)
		items.append(item)
	return {"seconds": seconds, "phase": phase, "gold": gold, "items": items}


## Juega `offline_sample_s` segundos sin tocar en una copia del estado. Segura si la arquera
## no baja del umbral de vida y mata al menos a un enemigo.
static func _sample(state: GameState, balance: Balance, phase: int) -> Dictionary:
	var copy := GameState.from_dict(state.to_dict())
	copy.phase = phase
	copy.gold = BigNum.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("offline:%d:%d" % [state.rng_seed, phase])
	var battle := Battle.new(copy, balance, rng)
	battle.farm = true
	var safe_hp := ArcherStats.max_hp(copy, balance).mul(
		BigNum.from_float(balance.param("offline_safe_hp_pct") / 100.0)
	)
	var kills := 0
	var ticks := roundi(balance.param("offline_sample_s") / balance.param("tick_s"))
	for t in ticks:
		for e in battle.tick():
			if e["type"] == "enemy_killed":
				kills += 1
			elif e["type"] == "death":
				return {}
		if battle.archer_hp.is_less_than(safe_hp):
			return {}
	if kills == 0:
		return {}
	return {"phase": phase, "gold": copy.gold, "kills": kills}
