extends GutTest

var balance: Balance
var state: GameState


func before_each() -> void:
	balance = Balance.load_default()
	state = GameState.new()


func test_buy_upgrade_with_exact_gold() -> void:
	state.gold = BigNum.from_float(5.0)
	assert_true(Economy.buy_upgrade(state, balance, "tap"))
	assert_true(state.gold.is_zero())
	assert_eq(state.level("tap"), 1)


func test_buy_upgrade_without_gold_changes_nothing() -> void:
	state.gold = BigNum.from_float(4.9)
	assert_false(Economy.buy_upgrade(state, balance, "tap"))
	assert_almost_eq(state.gold.to_float(), 4.9, 1e-9)
	assert_eq(state.level("tap"), 0)


func test_buy_talent_spends_seeds_and_respects_max() -> void:
	state.seeds = 3
	assert_true(Economy.buy_talent(state, balance, "gold"))
	assert_eq(state.seeds, 2)
	assert_eq(state.talent("gold"), 1)
	state.talents = {"gold": 100}
	state.seeds = 1000
	assert_false(Economy.buy_talent(state, balance, "gold"))
	assert_eq(state.seeds, 1000)


func test_buy_talent_without_seeds() -> void:
	state.talents = {"tap": 2}
	state.seeds = 2
	assert_false(Economy.buy_talent(state, balance, "tap"))
	assert_eq(state.talent("tap"), 2)


func test_can_harvest_from_phase_11_of_the_cycle() -> void:
	state.max_phase_cycle = 10
	assert_false(Economy.can_harvest(state))
	state.max_phase_cycle = 11
	assert_true(Economy.can_harvest(state))
	assert_eq(Economy.harvest_preview(state, balance), 12)


func test_harvest_resets_cycle_and_keeps_meta() -> void:
	state.phase = 11
	state.max_phase_cycle = 11
	state.best_phase = 15
	state.gold = BigNum.from_float(1000.0)
	state.upgrades = {"tap": 4}
	var amulet := Item.new()
	amulet.slot = "amulet"
	amulet.rarity = "tosco"
	amulet.stats = {"seeds_pct": 50.0}
	state.equipped = {"amulet": amulet}
	state.inventory.append(Item.new())
	state.materials = {"shard": 3}
	state.saga_pity = 4
	state.seeds = 5
	state.talents = {"tap": 1}
	assert_eq(Economy.harvest(state, balance), 18)  # 12 × 1,5 del amuleto
	assert_eq(state.seeds, 23)
	assert_eq(state.harvests, 1)
	assert_eq(state.phase, 1)
	assert_eq(state.max_phase_cycle, 1)
	assert_true(state.gold.is_zero())
	assert_eq(state.upgrades, {})
	assert_true(state.equipped.is_empty())
	assert_true(state.inventory.is_empty())
	assert_true(state.materials.is_empty())
	assert_eq(state.saga_pity, 4)
	assert_eq(state.talent("tap"), 1)
	assert_eq(state.best_phase, 15)


func test_harvest_too_early_does_nothing() -> void:
	state.phase = 7
	state.max_phase_cycle = 7
	state.gold = BigNum.from_float(50.0)
	assert_eq(Economy.harvest(state, balance), 0)
	assert_eq(state.phase, 7)
	assert_almost_eq(state.gold.to_float(), 50.0, 1e-9)
	assert_eq(state.harvests, 0)
