extends GutTest
## Objetivos de diseño que dependen de varios números a la vez.


## Tocar a 5 toques/s debe rendir entre 3 y 5 veces el ataque automático (GDD: "tocar ~×4").
func test_tapping_is_about_four_times_auto() -> void:
	var balance := Balance.load_default()
	var state := GameState.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var battle := Battle.new(state, balance, rng)
	var tapped := 0.0
	var auto := 0.0
	for t in 100:
		var events := battle.tick()
		if t % 2 == 0:
			events.append_array(battle.tap())
		for e in events:
			if e["type"] in ["tap_hit", "combo_hit"]:
				tapped += e["amount"].to_float()
			elif e["type"] == "auto_hit":
				auto += e["amount"].to_float()
	var ratio := tapped / auto
	assert_between(ratio, 3.0, 5.0, "toque/automático = %.2f" % ratio)
