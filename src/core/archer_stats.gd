class_name ArcherStats
## Estadísticas de la arquera calculadas a partir del estado y del equilibrio.


static func tap_damage(state: GameState, balance: Balance) -> BigNum:
	return _damage(state, balance, "tap", "tap_damage_base")


static func auto_damage(state: GameState, balance: Balance) -> BigNum:
	return _damage(state, balance, "auto", "auto_damage_base")


static func max_hp(state: GameState, balance: Balance) -> BigNum:
	var hp := balance.param("archer_hp_base") + balance.upgrade_bonus("hp", state.level("hp"))
	return BigNum.from_float(hp)


static func gold_mult(state: GameState, balance: Balance) -> float:
	return 1.0 + balance.talent_bonus("gold", state.talent("gold"))


## (base + mejoras) × (1 + arco) × (1 + talento)
static func _damage(state: GameState, balance: Balance, id: String, base_key: String) -> BigNum:
	var flat := balance.param(base_key) + balance.upgrade_bonus(id, state.level(id))
	var mult := (1.0 + state.bow_pct / 100.0) * (1.0 + balance.talent_bonus(id, state.talent(id)))
	return BigNum.from_float(flat * mult)
