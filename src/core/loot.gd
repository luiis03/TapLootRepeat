class_name Loot
## Loot básico del hito 1: solo arcos con un bonus de daño (%).


## Bonus del arco que cae, o -1 si no cae nada. El jefe siempre suelta uno.
static func roll(balance: Balance, rng: RandomNumberGenerator, phase: int, is_boss: bool) -> float:
	if not is_boss and rng.randf() >= balance.param("loot_chance"):
		return -1.0
	var base := rng.randf_range(balance.param("loot_min_pct"), balance.param("loot_max_pct"))
	return base * (1.0 + balance.param("loot_phase_growth") * (phase - 1))
