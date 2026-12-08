class_name Loot
## Caída de objetos: probabilidad, rareza, hueco y atributos (GDD §4; diseño del hito 2).

const SAGA_EFFECTS: Array[String] = ["ullr", "thor", "skadi", "fenrir"]


## Probabilidad de que un enemigo normal suelte un objeto; el hallazgo solo afecta a esto.
static func drop_chance(balance: Balance, find_pct: float) -> float:
	return minf(
		balance.param("loot_chance") * (1.0 + find_pct / 100.0), balance.param("loot_chance_cap")
	)


## Peso de cada rareza en la fase. Las marcadas `phase_scaled` crecen con la fase; Divino solo
## cae con `divine_unlocked`.
static func rarity_weights(balance: Balance, phase: int, boss: bool) -> Dictionary:
	var growth := minf(
		1.0 + balance.param("rarity_phase_step") * (phase - 1), balance.param("rarity_phase_cap")
	)
	var weights := {}
	for id in balance.rarity_ids():
		var row := balance.rarity(id)
		var w := float(row["boss_weight"] if boss else row["enemy_weight"])
		if row["phase_scaled"]:
			w *= growth
		if id == "divino" and balance.param("divine_unlocked") < 1.0:
			w = 0.0
		weights[id] = w
	return weights


static func roll_rarity(
	balance: Balance, rng: RandomNumberGenerator, phase: int, boss: bool
) -> String:
	return _pick(rng, rarity_weights(balance, phase, boss))


## Objeto nuevo de la rareza y nivel dados; sin hueco, se sortea entre los 6.
static func make_item(
	balance: Balance,
	rng: RandomNumberGenerator,
	rarity: String,
	level: int,
	slot := "",
	hall := {},
) -> Item:
	var item := Item.new()
	var slots := balance.slot_ids()
	item.slot = slot if slot != "" else slots[rng.randi_range(0, slots.size() - 1)]
	item.rarity = rarity
	item.level = level
	var row := balance.rarity(rarity)
	var count := rng.randi_range(int(row["stats_min"]), int(row["stats_max"]))
	var pool := balance.stat_ids_for_slot(item.slot)
	for i in mini(count, pool.size()):
		var id: String = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		item.stats[id] = roll_stat(balance, rng, id, rarity, level)
	if rarity in ["saga", "divino"]:
		var weights := {}
		for effect in SAGA_EFFECTS:  # los aún no descubiertos pesan más
			weights[effect] = 1.0 if hall.has(effect) else balance.param("undiscovered_saga_weight")
		item.saga = _pick(rng, weights)
	return item


## U(mín, máx) × calidad de la rareza × s(nivel).
static func roll_stat(
	balance: Balance, rng: RandomNumberGenerator, id: String, rarity: String, level: int
) -> float:
	var row := balance.stat(id)
	var base := rng.randf_range(float(row["min"]), float(row["max"]))
	return base * float(balance.rarity(rarity)["quality"]) * balance.stat_level_mult(id, level)


## Objeto de un enemigo normal, o null si no suelta nada.
static func roll_enemy(
	balance: Balance, rng: RandomNumberGenerator, phase: int, find_pct: float, hall := {}
) -> Item:
	if rng.randf() >= drop_chance(balance, find_pct):
		return null
	return make_item(balance, rng, roll_rarity(balance, rng, phase, false), phase, "", hall)


## Objetos del jefe (1–3). El primer jefe de la partida da al menos un Rúnico, y tras
## `saga_pity_bosses` jefes seguidos sin Saga el siguiente la garantiza. Actualiza esos contadores.
static func roll_boss(
	balance: Balance, rng: RandomNumberGenerator, state: GameState
) -> Array[Item]:
	var counts := {
		1: balance.param("boss_items_w1"),
		2: balance.param("boss_items_w2"),
		3: balance.param("boss_items_w3"),
	}
	var rarities: Array[String] = []
	for i in int(_pick(rng, counts)):
		rarities.append(roll_rarity(balance, rng, state.phase, true))
	var runico := balance.rarity_index("runico")
	var below_runico := func(r: String) -> bool: return balance.rarity_index(r) < runico
	if state.bosses_beaten == 0 and rarities.all(below_runico):
		rarities[0] = "runico"
	if not rarities.has("saga") and state.saga_pity >= int(balance.param("saga_pity_bosses")):
		rarities[0] = "saga"
	state.saga_pity = 0 if rarities.has("saga") else state.saga_pity + 1
	state.bosses_beaten += 1
	var items: Array[Item] = []
	for r in rarities:
		items.append(make_item(balance, rng, r, state.phase, "", state.hall))
	return items


static func _pick(rng: RandomNumberGenerator, weights: Dictionary) -> Variant:
	var total := 0.0
	for key: Variant in weights:
		total += float(weights[key])
	var roll := rng.randf() * total
	var last: Variant = null
	for key: Variant in weights:
		if float(weights[key]) <= 0.0:
			continue
		last = key
		roll -= float(weights[key])
		if roll < 0.0:
			return key
	return last
