extends GutTest
## El jugador automático del simulador juega con el núcleo real.


func test_bot_progresses_and_logs_the_first_boss() -> void:
	var bot := SimBot.new(Balance.load_default(), 1)
	bot.run(300)
	assert_almost_eq(bot.seconds, 300.0, 0.01)
	assert_gt(bot.state.best_phase, 10)
	assert_eq(bot.log[0]["type"], "boss")
	assert_eq(bot.log[0]["phase"], 10)
	assert_gt(bot.state.level("tap"), 0)
	assert_false(bot.state.equipped.is_empty())


func test_bot_harvests_when_stuck() -> void:
	var bot := SimBot.new(Balance.load_default(), 1)
	bot.harvest_after_s = 30.0
	bot.run(600)
	var harvests := bot.log.filter(func(e: Dictionary) -> bool: return e["type"] == "harvest")
	assert_gt(harvests.size(), 0)
	assert_eq(bot.state.harvests, harvests.size())
	assert_gt(bot.state.talent("tap") + bot.state.talent("auto") + bot.state.talent("gold"), 0)


func test_bot_is_deterministic() -> void:
	var a := SimBot.new(Balance.load_default(), 3)
	var b := SimBot.new(Balance.load_default(), 3)
	a.run(120)
	b.run(120)
	assert_eq(a.state.to_dict(), b.state.to_dict())


func test_upgrade_milestones_double_the_effect() -> void:
	var balance := Balance.load_default()
	assert_almost_eq(balance.upgrade_bonus("tap", 11), 11.0, 1e-9)
	assert_almost_eq(balance.upgrade_bonus("tap", 12), 24.0, 1e-9)
	assert_almost_eq(balance.upgrade_bonus("hp", 24), 960.0, 1e-9)
	assert_almost_eq(balance.upgrade_bonus("ravens", 24), 2.4, 1e-9)
	assert_eq(balance.upgrade_bonus("tap", 100000), 1e300)
