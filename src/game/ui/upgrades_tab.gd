extends VBoxContainer
## Pestaña Mejoras: subir con oro el daño de toque, el automático y la vida.

signal changed

const NAMES := {
	"tap": "Daño de toque",
	"auto": "Daño automático",
	"hp": "Vida",
	"ravens": "Cuervos de Odín",
	"wolf": "Lobo",
}

var state: GameState
var balance: Balance
var _buttons := {}


func _ready() -> void:
	for id in balance.upgrade_ids():
		var button := Button.new()
		button.custom_minimum_size.y = 80
		button.add_theme_font_size_override("font_size", 26)
		button.pressed.connect(_buy.bind(id))
		add_child(button)
		_buttons[id] = button
	refresh()


func refresh() -> void:
	for id: String in _buttons:
		var level := state.level(id)
		var cost := balance.upgrade_cost(id, level)
		var button: Button = _buttons[id]
		button.text = (
			"%s  nv %d (+%s)   ·   %s oro"
			% [
				NAMES.get(id, id),
				level,
				BigNum.from_float(balance.upgrade_bonus(id, level)).format(),
				cost.format()
			]
		)
		button.disabled = state.gold.is_less_than(cost)


func _buy(id: String) -> void:
	if Economy.buy_upgrade(state, balance, id):
		changed.emit()
