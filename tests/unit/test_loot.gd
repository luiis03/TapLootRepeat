extends GutTest

var balance: Balance
var rng: RandomNumberGenerator


func before_each() -> void:
	balance = Balance.load_default()
	rng = RandomNumberGenerator.new()
	rng.seed = 1


func test_normal_enemy_drop_rate_near_8_percent() -> void:
	var drops := 0
	for i in 1000:
		if Loot.roll(balance, rng, 1, false) >= 0.0:
			drops += 1
	assert_between(drops, 50, 110)


func test_boss_always_drops() -> void:
	for i in 50:
		assert_true(Loot.roll(balance, rng, 10, true) >= 0.0)


func test_bonus_scales_with_phase() -> void:
	for i in 200:
		var pct := Loot.roll(balance, rng, 10, true)
		assert_between(pct, 14.0, 42.0)
	for i in 200:
		assert_between(Loot.roll(balance, rng, 1, true), 5.0, 15.0)
