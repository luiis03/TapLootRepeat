extends GutTest


func test_round_trip_keeps_everything() -> void:
	var state := GameState.new()
	state.phase = 14
	state.max_phase_cycle = 15
	state.best_phase = 22
	state.gold = BigNum.new(1.5, 400)
	state.upgrades = {"tap": 3, "hp": 1}
	var bow := Item.new()
	bow.slot = "bow"
	bow.rarity = "runico"
	bow.stats = {"tap_pct": 12.0}
	state.equipped = {"bow": bow}
	state.inventory.append(Item.from_dict(bow.to_dict()))
	state.materials = {"shard": 4, "dust": 1}
	state.auto_scrap = 1
	state.saga_pity = 7
	state.bosses_beaten = 9
	state.hall = {"ullr": {"tier": 2, "slot": "boots"}}
	state.hall_start = "ullr"
	bow.reforges = 3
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
	assert_eq(copy.equipped["bow"].stats, {"tap_pct": 12.0})
	assert_eq(copy.inventory.size(), 1)
	assert_eq(copy.inventory[0].rarity, "runico")
	assert_eq(copy.material("shard"), 4)
	assert_eq(copy.material("dust"), 1)
	assert_eq(copy.auto_scrap, 1)
	assert_eq(copy.saga_pity, 7)
	assert_eq(copy.bosses_beaten, 9)
	assert_eq(copy.hall, {"ullr": {"tier": 2, "slot": "boots"}})
	assert_eq(copy.hall_start, "ullr")
	assert_eq(copy.equipped["bow"].reforges, 3)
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
	assert_true(state.equipped.is_empty())
	assert_true(state.inventory.is_empty())
	assert_eq(state.auto_scrap, -1)


func test_old_save_with_bow_pct_loads_without_bow() -> void:
	var state := GameState.from_dict({"phase": 7, "bow_pct": 30.0})
	assert_eq(state.phase, 7)
	assert_true(state.equipped.is_empty())


func test_unknown_hall_effects_are_skipped() -> void:
	var state := GameState.from_dict(
		{"hall": {"ullr": {"tier": 1}, "loki": {"tier": 2}, "thor": 3}}
	)
	assert_eq(state.hall.keys(), ["ullr"])


func test_corrupt_items_are_skipped() -> void:
	var state := GameState.from_dict({"equipped": {"bow": "x"}, "inventory": [1, {"rarity": 2}]})
	assert_true(state.equipped.is_empty())
	assert_true(state.inventory.is_empty())


func test_rng_state_survives_a_save() -> void:
	var state := GameState.new()
	state.rng_seed = 9
	state.rng("loot").randi()
	var expected := state.rng("loot").randi()
	var fresh := GameState.new()
	fresh.rng_seed = 9
	fresh.rng("loot").randi()
	var loaded := GameState.from_dict(fresh.to_dict())
	assert_eq(loaded.rng("loot").randi(), expected)


func test_rngs_keep_their_old_seeds() -> void:
	var state := GameState.new()
	state.rng_seed = 9
	assert_eq(state.rng("loot").seed, 9)
	assert_eq(state.rng("crit").seed, hash("crit:9"))
	assert_eq(state.rng("forge").seed, hash("forge:9"))


func test_unused_loaded_rng_states_are_kept() -> void:
	var data := {"rng_seed": "9", "rng_states": {"forge": "12345"}, "last_seen": 77}
	var state := GameState.from_dict(data)
	assert_eq(state.to_dict()["rng_states"], {"forge": "12345"})
	assert_eq(state.last_seen, 77)
