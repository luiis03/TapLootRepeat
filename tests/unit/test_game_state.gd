extends GutTest


func test_round_trip_keeps_everything() -> void:
	var state := GameState.new()
	state.phase = 14
	state.max_phase_cycle = 15
	state.best_phase = 22
	state.gold = BigNum.new(1.5, 400)
	state.upgrades = {"tap": 3, "hp": 1}
	state.bow_pct = 27.5
	state.seeds = 40
	state.talents = {"gold": 2}
	state.harvests = 3
	state.rng_seed = 123456789
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_eq(copy.phase, 14)
	assert_eq(copy.max_phase_cycle, 15)
	assert_eq(copy.best_phase, 22)
	assert_true(copy.gold.equals(BigNum.new(1.5, 400)))
	assert_eq(copy.level("tap"), 3)
	assert_eq(copy.level("hp"), 1)
	assert_eq(copy.bow_pct, 27.5)
	assert_eq(copy.seeds, 40)
	assert_eq(copy.talent("gold"), 2)
	assert_eq(copy.harvests, 3)
	assert_eq(copy.rng_seed, 123456789)


func test_from_empty_dict_gives_defaults() -> void:
	var state := GameState.from_dict({})
	assert_eq(state.phase, 1)
	assert_eq(state.max_phase_cycle, 1)
	assert_true(state.gold.is_zero())
	assert_eq(state.level("tap"), 0)
	assert_eq(state.talent("tap"), 0)
	assert_eq(state.bow_pct, 0.0)
