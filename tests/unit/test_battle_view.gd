extends GutTest
## Humo de la vista de combate: nombres de zona y jefe, y toques en la runa de punto débil.


func _boss_battle(state: GameState, balance: Balance, phase: int) -> Battle:
	state.upgrades = {"tap": 1000000000000, "hp": 1000000000000}
	state.phase = phase
	var rng := RandomNumberGenerator.new()
	var battle := Battle.new(state, balance, rng)
	while not (battle.is_boss and battle.has_enemy()):
		if battle.has_enemy():
			battle.tap()
		else:
			battle.tick()
	state.upgrades["tap"] = 0
	return battle


func _click(view: BattleView, pos: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = pos
	view._arena.gui_input.emit(event)


func test_header_and_boss_names_and_rune_taps() -> void:
	var balance := Balance.load_default()
	var state := GameState.new()
	var battle := _boss_battle(state, balance, 20)
	var view := BattleView.new()
	view.size = Vector2(1080, 1100)
	add_child_autofree(view)
	await wait_process_frames(2)
	watch_signals(view)
	view.refresh(battle, state, balance)
	assert_string_contains(view._header.text, "La aldea")
	assert_string_contains(view._enemy_label.text, "Tomte furioso")
	_click(view, Vector2(5, 5))
	assert_signal_emitted_with_parameters(view, "tapped", [-1])
	for i in 60:
		battle.tick()
	view.refresh(battle, state, balance)
	assert_true(view._rune.visible)
	_click(view, view._rune.get_rect().get_center())
	assert_signal_emitted_with_parameters(view, "tapped", [battle.weak_point])
