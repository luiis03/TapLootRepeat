extends VBoxContainer
## Pestaña Equipo: los 6 huecos, el inventario con su flecha de comparación, el desguace
## (a mano y automático) y los materiales.

signal changed

const ARROWS := {1: "▲", 0: "=", -1: "▼"}
const ARROW_COLORS := {1: Color(0.4, 1, 0.4), 0: Color(0.7, 0.7, 0.7), -1: Color(1, 0.4, 0.4)}

var state: GameState
var balance: Balance
var _slots := VBoxContainer.new()
var _materials := Label.new()
var _auto_scrap := OptionButton.new()
var _list := VBoxContainer.new()


func _ready() -> void:
	add_child(_slots)
	var bar := HBoxContainer.new()
	_materials.size_flags_horizontal = SIZE_EXPAND_FILL
	_materials.add_theme_font_size_override("font_size", 22)
	bar.add_child(_materials)
	_auto_scrap.add_theme_font_size_override("font_size", 22)
	_auto_scrap.add_item("Desguace auto: no", 0)
	for i in balance.rarity_index(Inventory.MAX_AUTO_SCRAP) + 1:
		var id := balance.rarity_ids()[i]
		_auto_scrap.add_item("Desguace auto: hasta %s" % ItemText.RARITIES[id], i + 1)
	_auto_scrap.item_selected.connect(_on_auto_scrap)
	bar.add_child(_auto_scrap)
	add_child(bar)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_list)
	add_child(scroll)
	refresh()


func refresh() -> void:
	_clear(_slots)
	for slot in balance.slot_ids():
		var label := _label(22)
		if state.equipped.has(slot):
			var item: Item = state.equipped[slot]
			label.text = "%s: %s" % [ItemText.title(item), ItemText.stats_line(item)]
			label.add_theme_color_override("font_color", ItemText.color(item))
		else:
			label.text = "%s: vacío" % ItemText.SLOTS[slot]
		_slots.add_child(label)
	var mats: Array[String] = []
	for id: String in ItemText.MATERIALS:
		mats.append("%s %d" % [ItemText.MATERIALS[id], state.material(id)])
	_materials.text = (
		"%s   ·   Inventario %d/%d"
		% ["  ".join(mats), state.inventory.size(), int(balance.param("inventory_slots"))]
	)
	_auto_scrap.select(state.auto_scrap + 1)
	_clear(_list)
	for i in state.inventory.size():
		_list.add_child(_row(i, state.inventory[i]))


func _row(index: int, item: Item) -> Control:
	var row := HBoxContainer.new()
	var cmp := Inventory.compare(state, balance, item)
	var arrow := _label(30)
	arrow.text = ARROWS[cmp]
	arrow.add_theme_color_override("font_color", ARROW_COLORS[cmp])
	row.add_child(arrow)
	var text := _label(20)
	text.text = "%s\n%s" % [ItemText.title(item), ItemText.stats_line(item)]
	text.add_theme_color_override("font_color", ItemText.color(item))
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(text)
	row.add_child(_button("Equipar", _on_equip.bind(index)))
	row.add_child(_button("Desguazar", _on_scrap.bind(index)))
	return row


func _on_equip(index: int) -> void:
	if Inventory.equip(state, index):
		changed.emit()


func _on_scrap(index: int) -> void:
	if Inventory.scrap(state, balance, index):
		changed.emit()


func _on_auto_scrap(option: int) -> void:
	state.auto_scrap = option - 1
	changed.emit()


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(140, 64)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(action)
	return button


func _label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	return label


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
