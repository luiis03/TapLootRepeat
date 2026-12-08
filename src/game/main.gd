extends Control
## Pantalla gris del hito 1: une el núcleo (Battle, Economy) con la vista y el guardado.

const UpgradesTab := preload("res://src/game/ui/upgrades_tab.gd")
const EquipmentTab := preload("res://src/game/ui/equipment_tab.gd")
const ForgeTab := preload("res://src/game/ui/forge_tab.gd")
const HallTab := preload("res://src/game/ui/hall_tab.gd")
const TalentsTab := preload("res://src/game/ui/talents_tab.gd")

var _balance := Balance.load_default()
var _save := SaveService.new()
var _state: GameState
var _rng: RandomNumberGenerator
var _battle: Battle
var _step: FixedStep
var _view: BattleView
var _tabs := TabContainer.new()
var _upgrades: UpgradesTab
var _gear_dirty := true
## La Herrería solo muestra lo equipado y el Salón solo cambia con una Saga nueva: se
## reconstruyen aparte para no comerse toques cada vez que algo cae al inventario.
var _forge_dirty := true
var _hall_dirty := true
## Reforja y ascenso con su propio generador, para no alterar la secuencia del botín.
var _forge_rng: RandomNumberGenerator
var _equipment: EquipmentTab
var _forge: ForgeTab
var _hall: HallTab
var _talents: TalentsTab
## El hueco de tiempo de la vuelta ya se cobró en RESUMED.
var _gap_paid := false


func _ready() -> void:
	_state = _save.load_state()
	Inventory.drop_unknown(_state, _balance)
	for item: Item in _state.equipped.values() + _state.inventory:  # partidas de antes del Salón
		Hall.record(_state, item)
	_rng = _state.rng("loot")
	_forge_rng = _state.rng("forge")
	_step = FixedStep.new(_balance.param("tick_s"))
	_build_ui()
	_new_battle()
	_collect_offline()


func _process(delta: float) -> void:
	# Un hueco largo entre fotogramas (pestaña web oculta, app parada) cuenta como ausencia;
	# si ya se cobró al volver (RESUMED), se descarta para no pagarlo dos veces.
	if delta >= _balance.param("offline_min_s"):
		if not _gap_paid:
			_collect_offline(mini(int(delta), int(_balance.param("offline_cap_h") * 3600.0)))
		_gap_paid = false
		return
	_gap_paid = false
	var dirty := false
	for i in _step.advance(delta):
		dirty = _handle(_battle.tick()) or dirty
	if dirty:
		_refresh_tabs()
	_view.refresh(_battle, _state, _balance)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		if _state != null:
			_save.save(_state)
	elif what == NOTIFICATION_APPLICATION_RESUMED and _battle != null:
		_collect_offline()
		_gap_paid = true


## Progreso sin conexión: por defecto desde el último guardado; o `seconds` dados. Lo suma,
## guarda y lo cuenta en un aviso.
func _collect_offline(seconds := -1) -> void:
	if seconds < 0:
		seconds = Offline.elapsed(_state, _balance, int(Time.get_unix_time_from_system()))
	var gains := Offline.apply(_state, _balance, seconds)
	_save.save(_state)
	if gains.is_empty():
		return
	_gear_dirty = true
	_forge_dirty = true
	_hall_dirty = true
	_refresh_tabs()
	seconds = gains["seconds"]
	var dialog := AcceptDialog.new()
	dialog.title = "Mientras no estabas"
	dialog.dialog_text = (
		"%d h %d min en la fase %d\n+%s de oro\n%d objetos"
		% [
			seconds / 3600,
			seconds % 3600 / 60,
			gains["phase"],
			gains["gold"].format(),
			gains["items"].size()
		]
	)
	dialog.confirmed.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered()


## Pasa los eventos a la vista y guarda (una vez) en los momentos clave. Devuelve si cambió el
## oro; si cambió el equipo lo marca para reconstruir la pestaña Equipo solo entonces.
func _handle(events: Array[Dictionary]) -> bool:
	if events.is_empty():
		return false
	_view.show_events(events)
	var dirty := false
	var needs_save := false
	for e in events:
		match e["type"]:
			"phase_cleared", "death", "act_cleared":
				needs_save = true
				dirty = true
			"enemy_killed":
				dirty = true
			"loot":
				needs_save = true
				_gear_dirty = true
				_forge_dirty = _forge_dirty or e["result"] == "equipped"
				_hall_dirty = _hall_dirty or e["item"].saga != ""
				dirty = true
	if needs_save:
		_save.save(_state)
	return dirty


func _new_battle() -> void:
	_battle = Battle.new(_state, _balance, _rng)
	_gear_dirty = true
	_forge_dirty = true
	_hall_dirty = true
	_refresh_tabs()


func _on_tapped(spot: int) -> void:
	if _handle(_battle.tap(spot)):
		_refresh_tabs()


func _on_shield() -> void:
	_handle(_battle.activate_shield())


func _on_summon(kind: String) -> void:
	_handle(_battle.summon(kind))


func _on_bought() -> void:
	_save.save(_state)
	_refresh_tabs()


func _on_gear_changed() -> void:
	_gear_dirty = true
	_forge_dirty = true
	_on_bought()


func _on_harvested() -> void:
	_save.save(_state)
	_new_battle()


func _refresh_tabs() -> void:
	_upgrades.refresh()
	# reconstruir el inventario en cada muerte se comería los toques en Equipar/Desguazar
	if _gear_dirty:
		_gear_dirty = false
		_equipment.refresh()
	if _forge_dirty:
		_forge_dirty = false
		_forge.refresh()
	if _hall_dirty:
		_hall_dirty = false
		_hall.refresh()
	_forge.update_costs()
	_talents.refresh()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(root)
	_view = BattleView.new()
	_view.size_flags_vertical = SIZE_EXPAND_FILL
	_view.size_flags_stretch_ratio = 6.0
	_view.tapped.connect(_on_tapped)
	_view.shield_pressed.connect(_on_shield)
	_view.summon_pressed.connect(_on_summon)
	root.add_child(_view)

	_tabs.size_flags_vertical = SIZE_EXPAND_FILL
	_tabs.size_flags_stretch_ratio = 4.0
	_tabs.add_theme_font_size_override("font_size", 24)
	root.add_child(_tabs)
	_upgrades = _add_tab(UpgradesTab.new(), "Mejoras")
	_upgrades.changed.connect(_on_bought)
	_equipment = _add_tab(EquipmentTab.new(), "Equipo")
	_equipment.changed.connect(_on_gear_changed)
	_forge = _add_tab(ForgeTab.new(), "Herrería")
	_forge.changed.connect(_on_gear_changed)
	_talents = _add_tab(TalentsTab.new(), "Yggdrasil")
	_talents.changed.connect(_on_bought)
	_talents.harvested.connect(_on_harvested)
	_hall = _add_tab(HallTab.new(), "Salón")
	_hall.changed.connect(_on_bought)


func _add_tab(tab: VBoxContainer, title: String) -> VBoxContainer:
	tab.name = title
	tab.set("state", _state)
	tab.set("balance", _balance)
	tab.set("rng", _forge_rng)
	_tabs.add_child(tab)
	return tab
