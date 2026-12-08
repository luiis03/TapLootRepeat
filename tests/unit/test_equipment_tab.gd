extends GutTest
## Humo de la pestaña Equipo: se construye con objetos y sus botones cambian el estado.

const EquipmentTab := preload("res://src/game/ui/equipment_tab.gd")


func test_tab_lists_items_and_buttons_work() -> void:
	var balance := Balance.load_default()
	var state := GameState.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 5:
		Inventory.receive(state, balance, Loot.make_item(balance, rng, "saga", 4, "bow"))
	var tab: VBoxContainer = EquipmentTab.new()
	tab.state = state
	tab.balance = balance
	add_child_autofree(tab)
	watch_signals(tab)
	var scrap := tab.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.text == "Desguazar"
	)
	assert_eq(scrap.size(), 4)  # el primero se equipó; quedan 4 guardados
	scrap[0].pressed.emit()
	assert_eq(state.inventory.size(), 3)
	assert_eq(state.material("dust"), 3)
	assert_signal_emitted(tab, "changed")


func test_auto_scrap_options_stop_at_runico() -> void:
	var tab: VBoxContainer = EquipmentTab.new()
	tab.state = GameState.new()
	tab.balance = Balance.load_default()
	add_child_autofree(tab)
	var option: OptionButton = tab.find_children("*", "OptionButton", true, false)[0]
	assert_eq(option.item_count, 4)  # no, Tosco, Tallado, Rúnico


func test_forge_and_hall_tabs_work() -> void:
	var balance := Balance.load_default()
	var state := GameState.new()
	var rng := RandomNumberGenerator.new()
	state.gold = BigNum.from_float(1e9)
	state.materials = {"shard": 6}
	Inventory.receive(state, balance, Loot.make_item(balance, rng, "tosco", 1, "bow"))
	Inventory.receive(state, balance, Loot.make_item(balance, rng, "saga", 1, "boots"))
	var forge: VBoxContainer = preload("res://src/game/ui/forge_tab.gd").new()
	forge.state = state
	forge.balance = balance
	forge.rng = rng
	add_child_autofree(forge)
	var ascend := forge.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.text.begins_with("Ascender")
	)
	assert_eq(ascend.size(), 1)  # el Tosco; la Saga no asciende
	ascend[0].pressed.emit()
	assert_eq(state.equipped["bow"].rarity, "tallado")
	var hall: VBoxContainer = preload("res://src/game/ui/hall_tab.gd").new()
	hall.state = state
	hall.balance = balance
	add_child_autofree(hall)
	var option: OptionButton = hall.find_children("*", "OptionButton", true, false)[0]
	assert_eq(option.item_count, 2)  # ninguna + la Saga descubierta
	option.item_selected.emit(1)
	assert_eq(state.hall_start, state.equipped["boots"].saga)
