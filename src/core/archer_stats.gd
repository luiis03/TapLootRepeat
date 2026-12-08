class_name ArcherStats
## Estadísticas de la arquera calculadas a partir del estado (mejoras, talentos y equipo)
## y del equilibrio.


static func tap_damage(state: GameState, balance: Balance) -> BigNum:
	return _damage(state, balance, "tap", "tap_damage_base", "tap_pct")


static func auto_damage(state: GameState, balance: Balance) -> BigNum:
	return _damage(state, balance, "auto", "auto_damage_base", "auto_pct")


static func max_hp(state: GameState, balance: Balance) -> BigNum:
	var hp := balance.param("archer_hp_base") + balance.upgrade_bonus("hp", state.level("hp"))
	return BigNum.from_float(hp * (1.0 + stat(state, balance, "hp_pct") / 100.0))


static func gold_mult(state: GameState, balance: Balance) -> float:
	var talent := balance.talent_bonus("gold", state.talent("gold"))
	return 1.0 + talent + stat(state, balance, "gold_pct") / 100.0


## Suma de un atributo en los huecos equipados, con su tope.
static func stat(state: GameState, balance: Balance, id: String) -> float:
	var total := 0.0
	for item: Item in state.equipped.values():
		total += float(item.stats.get(id, 0.0))
	return minf(total, balance.stat_cap(id))


static func crit_mult(state: GameState, balance: Balance) -> float:
	return balance.param("crit_mult_base") + stat(state, balance, "crit_dmg") / 100.0


## Reducción del golpe enemigo en la fase dada: a/(1+a), con a = Σ armadura/100 × K(nivel)/K(fase).
## Así una pieza recién caída rinde lo mismo en cualquier fase y la vieja pierde valor.
static func armor_reduction(state: GameState, balance: Balance, phase: int) -> float:
	var a := 0.0
	for item: Item in state.equipped.values():
		var pct := float(item.stats.get("armor", 0.0))
		if pct > 0.0:
			a += pct / 100.0 * pow(balance.param("armor_k_growth"), item.level - phase)
	return minf(a / (1.0 + a), balance.param("armor_cap_pct") / 100.0)


## Nivel del efecto Saga en el equipo: 0 sin él, 1 Saga, 2 Divino (el mejor, no se acumulan).
static func saga_tier(state: GameState, effect: String) -> int:
	var tier := 0
	for item: Item in state.equipped.values():
		if item.saga == effect:
			tier = maxi(tier, 2 if item.rarity == "divino" else 1)
	return tier


## (base + mejoras) × (1 + equipo %) × (1 + talento) × Salón de Sagas
static func _damage(
	state: GameState, balance: Balance, id: String, base_key: String, gear_stat: String
) -> BigNum:
	var flat := balance.param(base_key) + balance.upgrade_bonus(id, state.level(id))
	var gear := 1.0 + stat(state, balance, gear_stat) / 100.0
	var mult := gear * (1.0 + balance.talent_bonus(id, state.talent(id)))
	mult *= Hall.damage_mult(state, balance)
	return BigNum.from_float(flat * mult)
