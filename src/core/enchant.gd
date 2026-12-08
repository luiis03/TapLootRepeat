class_name Enchant
## Herrería: reforjar un atributo y ascender la rareza (GDD §4; diseño del hito 2, §5).


## 5 × oro de un enemigo del nivel del objeto × k de su rareza × 1,5^reforjas previas.
static func reforge_cost(balance: Balance, item: Item) -> BigNum:
	var k := float(balance.rarity(item.rarity)["reforge_k"])
	var mult := balance.param("reforge_gold_mult") * k
	var growth := BigNum.from_float(balance.param("reforge_growth")).power(item.reforges)
	return balance.enemy_gold(item.level).mul(BigNum.from_float(mult)).mul(growth)


## Vuelve a tirar tipo y valor de un atributo; los demás quedan fijos. El efecto Saga no cambia.
static func reforge(
	state: GameState, balance: Balance, rng: RandomNumberGenerator, item: Item, stat_id: String
) -> bool:
	var cost := reforge_cost(balance, item)
	if not item.stats.has(stat_id) or state.gold.is_less_than(cost):
		return false
	state.gold = state.gold.sub(cost)
	var pool := balance.stat_ids_for_slot(item.slot).filter(
		func(id: String) -> bool: return id == stat_id or not item.stats.has(id)
	)
	var new_id: String = pool[rng.randi_range(0, pool.size() - 1)]
	var stats := {}
	for id: String in item.stats:  # mismo orden, con el atributo nuevo en su lugar
		if id == stat_id:
			stats[new_id] = Loot.roll_stat(balance, rng, new_id, item.rarity, item.level)
		else:
			stats[id] = item.stats[id]
	item.stats = stats
	item.reforges += 1
	return true


static func can_ascend(balance: Balance, item: Item) -> bool:
	return float(balance.rarity(item.rarity).get("ascend_gold", 0)) > 0.0


## Oro y materiales para subir una rareza: {"gold": BigNum, "shard": n, "vein": n, "dust": n}.
static func ascend_cost(balance: Balance, item: Item) -> Dictionary:
	var row := balance.rarity(item.rarity)
	var gold := balance.enemy_gold(item.level).mul(BigNum.from_float(float(row["ascend_gold"])))
	var cost := {"gold": gold}
	for id in Inventory.MATERIALS:
		cost[id] = int(row["ascend_" + id])
	return cost


## Sube Tosco → Tallado → Rúnico y completa los atributos que pida la nueva rareza.
static func ascend(
	state: GameState, balance: Balance, rng: RandomNumberGenerator, item: Item
) -> bool:
	if not can_ascend(balance, item):
		return false
	var cost := ascend_cost(balance, item)
	if state.gold.is_less_than(cost["gold"]):
		return false
	for id in Inventory.MATERIALS:
		if state.material(id) < int(cost[id]):
			return false
	state.gold = state.gold.sub(cost["gold"])
	for id in Inventory.MATERIALS:
		state.materials[id] = state.material(id) - int(cost[id])
	item.rarity = balance.rarity_ids()[balance.rarity_index(item.rarity) + 1]
	var pool := balance.stat_ids_for_slot(item.slot).filter(
		func(id: String) -> bool: return not item.stats.has(id)
	)
	while item.stats.size() < int(balance.rarity(item.rarity)["stats_min"]) and not pool.is_empty():
		var id: String = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		item.stats[id] = Loot.roll_stat(balance, rng, id, item.rarity, item.level)
	return true
