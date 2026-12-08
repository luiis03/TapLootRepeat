extends VBoxContainer
## Pestaña Salón de Sagas: efectos descubiertos, su bonus permanente y con cuál empezar
## el próximo ciclo.

signal changed

var state: GameState
var balance: Balance
var _bonus := Label.new()
var _list := VBoxContainer.new()
var _start := OptionButton.new()
var _start_ids: Array[String] = [""]


func _ready() -> void:
	_bonus.add_theme_font_size_override("font_size", 26)
	add_child(_bonus)
	add_child(_list)
	_start.add_theme_font_size_override("font_size", 22)
	_start.item_selected.connect(_on_start_selected)
	add_child(_start)
	refresh()


func refresh() -> void:
	var pct := (Hall.damage_mult(state, balance) - 1.0) * 100.0
	_bonus.text = "Salón de Sagas: +%d %% de daño permanente" % roundi(pct)
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_start.clear()
	_start_ids = [""]
	_start.add_item("Próximo ciclo: sin Saga inicial")
	for effect in Loot.SAGA_EFFECTS:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 22)
		if state.hall.has(effect):
			var divine: bool = int(state.hall[effect]["tier"]) >= 2
			label.text = "%s%s" % [ItemText.SAGAS[effect], " (Divino)" if divine else ""]
			label.add_theme_color_override(
				"font_color", ItemText.COLORS["divino" if divine else "saga"]
			)
			_start_ids.append(effect)
			_start.add_item("Próximo ciclo: empezar con %s" % ItemText.SAGAS[effect])
		else:
			label.text = "???  (aún no descubierta)"
		_list.add_child(label)
	_start.select(maxi(0, _start_ids.find(state.hall_start)))


func _on_start_selected(index: int) -> void:
	state.hall_start = _start_ids[index]
	changed.emit()
