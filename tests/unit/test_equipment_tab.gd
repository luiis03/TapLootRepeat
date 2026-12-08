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
