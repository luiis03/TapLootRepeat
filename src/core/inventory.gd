class_name Inventory
## Equipo e inventario: recibir lo que cae, equipar, desguazar y comparar objetos.

const MATERIALS: Array[String] = ["shard", "vein", "dust"]
## El desguace automático nunca pasa de Rúnico: una Saga no se puede fabricar.
const MAX_AUTO_SCRAP := "runico"


## Mete un objeto que acaba de caer. Devuelve "equipped" (hueco vacío), "stored" o
## "scrapped" (desguace automático o inventario lleno: nunca se pierde).
static func receive(state: GameState, balance: Balance, item: Item) -> String:
	Hall.record(state, item)
	if not state.equipped.has(item.slot):
		state.equipped[item.slot] = item
		return "equipped"
	var full := state.inventory.size() >= int(balance.param("inventory_slots"))
	var auto := mini(state.auto_scrap, balance.rarity_index(MAX_AUTO_SCRAP))
	if full or balance.rarity_index(item.rarity) <= auto:
		_salvage(state, balance, item)
		return "scrapped"
	state.inventory.append(item)
	return "stored"


## Equipa el objeto del inventario; el que estaba equipado ocupa su lugar.
static func equip(state: GameState, index: int) -> bool:
	if index < 0 or index >= state.inventory.size():
		return false
	var item := state.inventory[index]
	if state.equipped.has(item.slot):
		state.inventory[index] = state.equipped[item.slot]
	else:
		state.inventory.remove_at(index)
	state.equipped[item.slot] = item
	return true


## Quita objetos que las tablas actuales no conocen (partida antigua o dañada), para que
## nada falle al compararlos o desguazarlos.
static func drop_unknown(state: GameState, balance: Balance) -> void:
	var known := func(item: Item) -> bool:
		if not (item.slot in balance.slot_ids()) or balance.rarity_index(item.rarity) < 0:
			return false
		return item.stats.keys().all(
			func(id: String) -> bool: return not balance.stat(id).is_empty()
		)
	state.inventory = state.inventory.filter(known)
	for slot: String in state.equipped.keys():
		if slot != state.equipped[slot].slot or not known.call(state.equipped[slot]):
			state.equipped.erase(slot)


static func scrap(state: GameState, balance: Balance, index: int) -> bool:
	if index < 0 or index >= state.inventory.size():
		return false
	_salvage(state, balance, state.inventory.pop_at(index))
	return true


## Σ peso × valor / valor medio del atributo en Tosco a su nivel; ser Saga suma un bonus.
## La rareza ya pesa a través de la calidad de los valores.
static func score(balance: Balance, item: Item) -> float:
	var total := 0.0
	for id: String in item.stats:
		var row := balance.stat(id)
		var mean := (float(row["min"]) + float(row["max"])) / 2.0
		mean *= balance.stat_level_mult(id, item.level)
		total += float(row["weight"]) * item.stats[id] / mean
	if item.saga != "":
		total += balance.param("saga_score_bonus")
	return total


## 1 = mejor que lo equipado (o hueco vacío), -1 = peor, 0 = parecido (dentro del margen).
static func compare(state: GameState, balance: Balance, item: Item) -> int:
	if not state.equipped.has(item.slot):
		return 1
	var current := score(balance, state.equipped[item.slot])
	var candidate := score(balance, item)
	var margin := balance.param("compare_margin") * current
	if candidate > current + margin:
		return 1
	if candidate < current - margin:
		return -1
	return 0


static func _salvage(state: GameState, balance: Balance, item: Item) -> void:
	var row := balance.rarity(item.rarity)
	for id in MATERIALS:
		if int(row[id]) > 0:
			state.materials[id] = state.material(id) + int(row[id])
