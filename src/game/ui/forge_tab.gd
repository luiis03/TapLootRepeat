extends VBoxContainer
## Pestaña Herrería: reforjar un atributo o ascender la rareza de lo que llevas equipado.

signal changed

var state: GameState
var balance: Balance
var rng: RandomNumberGenerator
var _materials := Label.new()
var _list := VBoxContainer.new()
## [botón, comprobación de si se puede pagar] para actualizar sin reconstruir la lista.
var _affordable: Array = []


func _ready() -> void:
	_materials.add_theme_font_size_override("font_size", 22)
	add_child(_materials)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_list)
	add_child(scroll)
	refresh()


## Reconstruye la lista (cuando cambia el equipo).
func refresh() -> void:
	_affordable.clear()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for slot in balance.slot_ids():
		if state.equipped.has(slot):
			_add_item(state.equipped[slot])
	if _list.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "Equípate algo para poder encantarlo."
		empty.add_theme_font_size_override("font_size", 22)
		_list.add_child(empty)
	update_costs()


## Solo actualiza el oro, los materiales y qué botones se pueden pagar (cuando cambia el oro).
func update_costs() -> void:
	var mats: Array[String] = []
	for id: String in ItemText.MATERIALS:
		mats.append("%s %d" % [ItemText.MATERIALS[id], state.material(id)])
	_materials.text = "Oro %s   ·   %s" % [state.gold.format(), "  ".join(mats)]
	for entry: Array in _affordable:
		entry[0].disabled = not entry[1].call()


func _add_item(item: Item) -> void:
	var title := Label.new()
	title.text = (
		ItemText.title(item) + ("" if item.saga == "" else "  «%s»" % ItemText.SAGAS[item.saga])
	)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", ItemText.color(item))
	_list.add_child(title)
	var cost := Enchant.reforge_cost(balance, item)
	for id: String in item.stats:
		var text := (
			"Reforjar +%.1f %% %s   ·   %s oro"
			% [item.stats[id], ItemText.STATS[id], cost.format()]
		)
		var button := _button(text, _on_reforge.bind(item, id))
		_affordable.append([button, func() -> bool: return not state.gold.is_less_than(cost)])
		_list.add_child(button)
	if Enchant.can_ascend(balance, item):
		var price := Enchant.ascend_cost(balance, item)
		var parts: Array[String] = ["%s oro" % price["gold"].format()]
		for id: String in ItemText.MATERIALS:
			if int(price[id]) > 0:
				parts.append("%d %s" % [price[id], ItemText.MATERIALS[id]])
		var next := balance.rarity_ids()[balance.rarity_index(item.rarity) + 1]
		var button := _button(
			"Ascender a %s   ·   %s" % [ItemText.RARITIES[next], ", ".join(parts)],
			_on_ascend.bind(item)
		)
		_affordable.append([button, _can_pay.bind(price)])
		_list.add_child(button)


func _can_pay(price: Dictionary) -> bool:
	if state.gold.is_less_than(price["gold"]):
		return false
	for id in Inventory.MATERIALS:
		if state.material(id) < int(price[id]):
			return false
	return true


func _on_reforge(item: Item, stat_id: String) -> void:
	if Enchant.reforge(state, balance, rng, item, stat_id):
		changed.emit()


func _on_ascend(item: Item) -> void:
	if Enchant.ascend(state, balance, rng, item):
		changed.emit()


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 60
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(action)
	return button
