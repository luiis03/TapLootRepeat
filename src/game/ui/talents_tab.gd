extends VBoxContainer
## Pestaña Yggdrasil: talentos que se compran con Semillas y botón de la Siega.

signal changed
signal harvested

const NAMES := {"tap": "Toque", "auto": "Automático", "gold": "Oro"}

var state: GameState
var balance: Balance
var _seeds := Label.new()
var _buttons := {}
var _harvest := Button.new()
var _confirm := ConfirmationDialog.new()


func _ready() -> void:
	_seeds.add_theme_font_size_override("font_size", 30)
	add_child(_seeds)
	for id in balance.talent_ids():
		var button := Button.new()
		button.custom_minimum_size.y = 70
		button.add_theme_font_size_override("font_size", 24)
		button.pressed.connect(_buy.bind(id))
		add_child(button)
		_buttons[id] = button
	_harvest.custom_minimum_size.y = 90
	_harvest.add_theme_font_size_override("font_size", 28)
	_harvest.pressed.connect(_ask_harvest)
	add_child(_harvest)
	_confirm.confirmed.connect(_do_harvest)
	add_child(_confirm)
	refresh()


func refresh() -> void:
	_seeds.text = "Semillas de Yggdrasil: %d" % state.seeds
	for id: String in _buttons:
		var level := state.talent(id)
		var maxed := level >= balance.talent_max_level(id)
		var button: Button = _buttons[id]
		var cost := "máx." if maxed else "%d Semillas" % balance.talent_cost(level)
		button.text = (
			"%s  nv %d/%d   ·   %s" % [NAMES.get(id, id), level, balance.talent_max_level(id), cost]
		)
		button.disabled = maxed or state.seeds < balance.talent_cost(level)
	var preview := Economy.harvest_preview(state, balance)
	_harvest.disabled = not Economy.can_harvest(state)
	_harvest.text = (
		"Siega: +%d Semillas" % preview
		if Economy.can_harvest(state)
		else "Siega: vence al primer jefe (fase %d)" % Economy.HARVEST_PHASE
	)


func _buy(id: String) -> void:
	if Economy.buy_talent(state, balance, id):
		changed.emit()


func _ask_harvest() -> void:
	_confirm.dialog_text = (
		(
			"La Siega te da %d Semillas.\nVuelves a la fase 1 y pierdes oro, mejoras, equipo"
			+ " y materiales.\nEl Salón de Sagas se conserva."
		)
		% Economy.harvest_preview(state, balance)
	)
	_confirm.popup_centered()


func _do_harvest() -> void:
	if Economy.harvest(state, balance) > 0:
		harvested.emit()
