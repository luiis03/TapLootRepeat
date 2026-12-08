extends VBoxContainer
## Pestaña Equipo: de momento solo el arco y su bonus de daño.

var state: GameState
var _label := Label.new()


func _ready() -> void:
	_label.add_theme_font_size_override("font_size", 30)
	add_child(_label)
	refresh()


func refresh() -> void:
	if state.bow_pct > 0.0:
		_label.text = "Arco: +%.1f %% de daño" % state.bow_pct
	else:
		_label.text = "Arco: ninguno (caen al vencer enemigos)"
