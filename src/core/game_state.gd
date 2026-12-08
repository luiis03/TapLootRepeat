class_name GameState
extends RefCounted
## Estado de la partida: datos puros y serializables (sin lógica de combate).

var phase := 1
## Fase más alta alcanzada en este ciclo (se reinicia con la Siega).
var max_phase_cycle := 1
## Récord histórico; sobrevive a la Siega.
var best_phase := 1
var gold := BigNum.new()
## id de mejora -> nivel (se pierden con la Siega).
var upgrades := {}
## hueco -> Item equipado (se pierde con la Siega).
var equipped := {}
## Objetos guardados (se pierden con la Siega).
var inventory: Array[Item] = []
## Materiales de desguace: shard, vein, dust -> cantidad (se pierden con la Siega).
var materials := {}
## Índice de rareza hasta el que se desguaza solo lo que cae; -1 = desactivado.
var auto_scrap := -1
## Jefes seguidos sin soltar Saga (sobrevive a la Siega).
var saga_pity := 0
## Jefes vencidos en toda la partida (el primero garantiza un Rúnico).
var bosses_beaten := 0
## Salón de Sagas: efecto -> {"tier": 1 Saga / 2 Divino, "slot": hueco donde se descubrió}.
## Sobrevive a la Siega.
var hall := {}
## Efecto del Salón con el que empezar el próximo ciclo; "" = ninguno.
var hall_start := ""
var seeds := 0
## id de talento de Yggdrasil -> nivel.
var talents := {}
var harvests := 0
var rng_seed := 0
## Hora Unix del último guardado (para el progreso sin conexión). 0 = desconocida.
var last_seen := 0

## Generadores de azar por nombre ("loot", "crit", "forge"); su estado se guarda en la partida.
var _rngs := {}
## Estados leídos de la partida que aún no se han usado para crear su generador.
var _rng_states := {}


func level(id: String) -> int:
	return int(upgrades.get(id, 0))


func talent(id: String) -> int:
	return int(talents.get(id, 0))


func material(id: String) -> int:
	return int(materials.get(id, 0))


## Generador persistente: misma semilla inicial que antes del hito 3 ("loot" usa rng_seed tal
## cual, el resto hash("nombre:semilla")) y, si la partida lo guardó, su estado.
func rng(name: String) -> RandomNumberGenerator:
	if not _rngs.has(name):
		var gen := RandomNumberGenerator.new()
		gen.seed = rng_seed if name == "loot" else hash("%s:%d" % [name, rng_seed])
		if _rng_states.has(name):
			gen.state = _rng_states[name]
		_rngs[name] = gen
	return _rngs[name]


func to_dict() -> Dictionary:
	var rng_states := {}
	for name: String in _rng_states:
		rng_states[name] = str(_rng_states[name])
	for name: String in _rngs:
		rng_states[name] = str(_rngs[name].state)
	var gear := {}
	for slot: String in equipped:
		gear[slot] = equipped[slot].to_dict()
	return {
		"phase": phase,
		"max_phase_cycle": max_phase_cycle,
		"best_phase": best_phase,
		"gold": str(gold),
		"upgrades": upgrades.duplicate(),
		"equipped": gear,
		"inventory": inventory.map(func(it: Item) -> Dictionary: return it.to_dict()),
		"materials": materials.duplicate(),
		"auto_scrap": auto_scrap,
		"saga_pity": saga_pity,
		"bosses_beaten": bosses_beaten,
		"hall": hall.duplicate(true),
		"hall_start": hall_start,
		"seeds": seeds,
		"talents": talents.duplicate(),
		"harvests": harvests,
		# como texto: JSON guarda los números como float y perdería precisión en 64 bits
		"rng_seed": str(rng_seed),
		"rng_states": rng_states,
		"last_seen": last_seen,
	}


static func from_dict(data: Dictionary) -> GameState:
	var state := GameState.new()
	state.phase = int(data.get("phase", 1))
	state.max_phase_cycle = int(data.get("max_phase_cycle", state.phase))
	state.best_phase = int(data.get("best_phase", state.max_phase_cycle))
	state.gold = BigNum.from_string(str(data.get("gold", "0")))
	state.upgrades = _int_dict(data.get("upgrades", {}))
	var gear: Variant = data.get("equipped", {})
	if gear is Dictionary:
		for slot: Variant in gear:
			var item := Item.from_dict(gear[slot])
			if item != null:
				state.equipped[str(slot)] = item
	var bag: Variant = data.get("inventory", [])
	if bag is Array:
		for entry: Variant in bag:
			var item := Item.from_dict(entry)
			if item != null:
				state.inventory.append(item)
	state.materials = _int_dict(data.get("materials", {}))
	state.auto_scrap = int(data.get("auto_scrap", -1))
	state.saga_pity = int(data.get("saga_pity", 0))
	state.bosses_beaten = int(data.get("bosses_beaten", 0))
	var hall: Variant = data.get("hall", {})
	if hall is Dictionary:
		for effect: Variant in hall:
			var entry: Variant = hall[effect]
			if entry is Dictionary and str(effect) in Loot.SAGA_EFFECTS:
				state.hall[str(effect)] = {
					"tier": int(entry.get("tier", 1)), "slot": str(entry.get("slot", ""))
				}
	state.hall_start = str(data.get("hall_start", ""))
	state.seeds = int(data.get("seeds", 0))
	state.talents = _int_dict(data.get("talents", {}))
	state.harvests = int(data.get("harvests", 0))
	state.rng_seed = str(data.get("rng_seed", "0")).to_int()
	var rng_states: Variant = data.get("rng_states", {})
	if rng_states is Dictionary:
		for name: Variant in rng_states:
			state._rng_states[str(name)] = str(rng_states[name]).to_int()
	state.last_seen = int(data.get("last_seen", 0))
	return state


static func _int_dict(value: Variant) -> Dictionary:
	var result := {}
	if value is Dictionary:
		for key: Variant in value:
			result[str(key)] = int(value[key])
	return result
