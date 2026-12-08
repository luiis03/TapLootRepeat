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
## Bonus de daño (%) del arco equipado.
var bow_pct := 0.0
var seeds := 0
## id de talento de Yggdrasil -> nivel.
var talents := {}
var harvests := 0
var rng_seed := 0


func level(id: String) -> int:
	return int(upgrades.get(id, 0))


func talent(id: String) -> int:
	return int(talents.get(id, 0))


func to_dict() -> Dictionary:
	return {
		"phase": phase,
		"max_phase_cycle": max_phase_cycle,
		"best_phase": best_phase,
		"gold": str(gold),
		"upgrades": upgrades.duplicate(),
		"bow_pct": bow_pct,
		"seeds": seeds,
		"talents": talents.duplicate(),
		"harvests": harvests,
		# como texto: JSON guarda los números como float y perdería precisión en 64 bits
		"rng_seed": str(rng_seed),
	}


static func from_dict(data: Dictionary) -> GameState:
	var state := GameState.new()
	state.phase = int(data.get("phase", 1))
	state.max_phase_cycle = int(data.get("max_phase_cycle", state.phase))
	state.best_phase = int(data.get("best_phase", state.max_phase_cycle))
	state.gold = BigNum.from_string(str(data.get("gold", "0")))
	state.upgrades = _int_dict(data.get("upgrades", {}))
	state.bow_pct = float(data.get("bow_pct", 0.0))
	state.seeds = int(data.get("seeds", 0))
	state.talents = _int_dict(data.get("talents", {}))
	state.harvests = int(data.get("harvests", 0))
	state.rng_seed = str(data.get("rng_seed", "0")).to_int()
	return state


static func _int_dict(value: Variant) -> Dictionary:
	var result := {}
	if value is Dictionary:
		for key: Variant in value:
			result[str(key)] = int(value[key])
	return result
