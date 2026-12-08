class_name Hall
## Salón de Sagas: guarda cada efecto Saga descubierto (y si lo fue en Divino), da daño
## permanente y permite empezar el ciclo con una copia de nivel 1.


## Anota el efecto de un objeto Saga o Divino que acaba de conseguirse.
static func record(state: GameState, item: Item) -> void:
	if item.saga == "":
		return
	var tier := 2 if item.rarity == "divino" else 1
	var entry: Dictionary = state.hall.get(item.saga, {"tier": 0, "slot": item.slot})
	entry["tier"] = maxi(int(entry["tier"]), tier)
	state.hall[item.saga] = entry


## +5 % por cada Saga distinta, +10 % si también se descubrió en Divino.
static func damage_mult(state: GameState, balance: Balance) -> float:
	var pct := 0.0
	for effect: String in state.hall:
		var divine: bool = int(state.hall[effect]["tier"]) >= 2
		pct += balance.param("hall_divine_bonus" if divine else "hall_saga_bonus")
	return 1.0 + pct / 100.0


## Copia de nivel 1 (Saga, atributos nuevos) del efecto elegido, o null si no está en el Salón.
static func start_item(state: GameState, balance: Balance, rng: RandomNumberGenerator) -> Item:
	if not state.hall.has(state.hall_start):
		return null
	var slot := str(state.hall[state.hall_start]["slot"])
	var item := Loot.make_item(balance, rng, "saga", 1, slot)
	item.saga = state.hall_start
	return item
