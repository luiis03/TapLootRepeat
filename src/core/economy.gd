class_name Economy
## Compras con oro, talentos de Yggdrasil y la Siega. Si algo no se puede hacer, devuelve false/0
## sin tocar el estado.

## Fase que hay que alcanzar en el ciclo para poder hacer la Siega (vencer al primer jefe).
const HARVEST_PHASE := 11


static func buy_upgrade(state: GameState, balance: Balance, id: String) -> bool:
	var cost := balance.upgrade_cost(id, state.level(id))
	if state.gold.is_less_than(cost):
		return false
	state.gold = state.gold.sub(cost)
	state.upgrades[id] = state.level(id) + 1
	return true


static func buy_talent(state: GameState, balance: Balance, id: String) -> bool:
	var level := state.talent(id)
	var cost := balance.talent_cost(level)
	if level >= balance.talent_max_level(id) or state.seeds < cost:
		return false
	state.seeds -= cost
	state.talents[id] = level + 1
	return true


static func can_harvest(state: GameState) -> bool:
	return state.max_phase_cycle >= HARVEST_PHASE


static func harvest_preview(state: GameState, balance: Balance) -> int:
	if not can_harvest(state):
		return 0
	var bonus := 1.0 + ArcherStats.stat(state, balance, "seeds_pct") / 100.0
	return int(balance.seeds_for(state.max_phase_cycle) * bonus)


## La Siega: suma Semillas y empieza un ciclo nuevo. Se pierden oro, mejoras, equipo, inventario
## y materiales; se conservan Semillas, talentos, récord y la protección de Saga.
static func harvest(state: GameState, balance: Balance) -> int:
	var seeds := harvest_preview(state, balance)
	if seeds == 0:
		return 0
	state.seeds += seeds
	state.harvests += 1
	state.phase = 1
	state.max_phase_cycle = 1
	state.gold = BigNum.new()
	state.upgrades = {}
	state.equipped = {}
	state.inventory.clear()
	state.materials = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("hall:%d:%d" % [state.rng_seed, state.harvests])
	var start := Hall.start_item(state, balance, rng)
	if start != null:
		state.equipped[start.slot] = start
	return seeds
