class_name BattleView
extends VBoxContainer
## Parte superior de la pantalla gris: cabecera, combate y fila de habilidades.
## Solo dibuja: lee la Battle y los eventos que le pasa main.gd, y avisa de los toques.

signal tapped
signal shield_pressed
signal summon_pressed(kind: String)

const ARCHER_TEX := preload("res://assets/placeholder/archer.png")
const ENEMY_TEX := preload("res://assets/placeholder/scarecrow.png")
const SUMMON_NAMES := {"ravens": "Cuervos", "wolf": "Lobo"}
const LOOT_TAGS := {"equipped": " (equipado)", "stored": "", "scrapped": " (desguazado)"}

var _header := Label.new()
var _arena := Control.new()
var _archer := TextureRect.new()
var _enemy := TextureRect.new()
var _archer_bar := ProgressBar.new()
var _enemy_bar := ProgressBar.new()
var _enemy_label := Label.new()
var _bell := Label.new()
var _combo := ProgressBar.new()
var _shield := Button.new()
var _summons := {"ravens": Button.new(), "wolf": Button.new()}
var _enemy_home := Vector2.ZERO


func _ready() -> void:
	_header.add_theme_font_size_override("font_size", 30)
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_header)

	_arena.size_flags_vertical = SIZE_EXPAND_FILL
	_arena.clip_contents = true
	_arena.mouse_filter = MOUSE_FILTER_STOP
	_arena.gui_input.connect(_on_arena_input)
	add_child(_arena)
	_place_sprite(_archer, ARCHER_TEX, 0.08)
	_place_sprite(_enemy, ENEMY_TEX, 0.55)
	_enemy.flip_h = true
	_place_bar(_archer_bar, 0.05, Color(0.3, 0.7, 0.3))
	_place_bar(_enemy_bar, 0.52, Color(0.75, 0.25, 0.2))
	_enemy_label.position = Vector2(0, 50)
	_enemy_label.anchor_left = 0.52
	_enemy_label.add_theme_font_size_override("font_size", 22)
	_arena.add_child(_enemy_label)
	_bell.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_bell.offset_top = 90
	_bell.grow_horizontal = GROW_DIRECTION_BOTH
	_bell.add_theme_font_size_override("font_size", 64)
	_bell.add_theme_color_override("font_color", Color(1, 0.85, 0.2))
	_arena.add_child(_bell)

	var skills := HBoxContainer.new()
	skills.custom_minimum_size.y = 90
	_combo.size_flags_horizontal = SIZE_EXPAND_FILL
	_combo.size_flags_vertical = SIZE_SHRINK_CENTER
	_combo.custom_minimum_size.y = 30
	_combo.max_value = 1.0
	_combo.show_percentage = false
	skills.add_child(_combo)
	_shield.custom_minimum_size = Vector2(260, 80)
	_shield.add_theme_font_size_override("font_size", 26)
	_shield.pressed.connect(shield_pressed.emit)
	skills.add_child(_shield)
	for kind: String in _summons:
		var button: Button = _summons[kind]
		button.custom_minimum_size = Vector2(200, 80)
		button.add_theme_font_size_override("font_size", 24)
		button.pressed.connect(summon_pressed.emit.bind(kind))
		skills.add_child(button)
	add_child(skills)


func refresh(battle: Battle, state: GameState, balance: Balance) -> void:
	var lap := (state.phase - 1) / 10 + 1
	_header.text = "Fase %d · Vuelta %d · Oro %s" % [state.phase, lap, state.gold.format()]
	_archer_bar.value = _safe_ratio(battle.archer_hp, ArcherStats.max_hp(state, balance))
	_enemy.visible = battle.has_enemy()
	_enemy_bar.visible = battle.has_enemy()
	_enemy_bar.value = _safe_ratio(battle.enemy_hp, battle.enemy_max_hp)
	_enemy.modulate = Color(1.0, 0.6, 0.6) if battle.is_boss else Color.WHITE
	if battle.is_boss:
		var fury := "  FURIA %d" % battle.fury_level if battle.fury_level > 0 else ""
		_enemy_label.text = "JEFE%s" % fury
	else:
		_enemy_label.text = "Enemigo %d/%d" % [battle.enemy_index + 1, battle.enemies_total]
	_bell.visible = battle.bell_time_left > 0.0
	_bell.text = "¡CAMPANA! %.1f" % battle.bell_time_left
	_combo.value = battle.combo
	var cooldown := battle.shield_cooldown
	_shield.disabled = cooldown > 0.0
	_shield.text = "Espíritu" if cooldown <= 0.0 else "Espíritu %.1f s" % cooldown
	for kind: String in _summons:
		var button: Button = _summons[kind]
		var left := battle.summon_cooldown(kind)
		var label: String = SUMMON_NAMES[kind]
		button.disabled = left > 0.0 or battle.summon_active(kind)
		button.text = label if left <= 0.0 else "%s %d s" % [label, ceili(left)]


func show_events(events: Array[Dictionary]) -> void:
	for e in events:
		match e["type"]:
			"tap_hit", "auto_hit":
				if e.get("crit", false):
					_float_text(e["amount"].format() + "!", Color(1, 0.9, 0.4), 0.65, 40)
				else:
					_float_text(e["amount"].format(), Color.WHITE, 0.65)
			"combo_hit":
				_float_text(e["amount"].format() + "!", Color(1, 0.8, 0.2), 0.65, 48)
				_shake()
			"archer_hit", "bell_hit":
				_float_text("-" + e["amount"].format(), Color(1, 0.4, 0.4), 0.15)
			"blocked":
				_float_text("¡Bloqueado!", Color(0.5, 0.8, 1), 0.15, 40)
			"loot":
				var item: Item = e["item"]
				var tag: String = LOOT_TAGS.get(e["result"], "")
				_float_text(ItemText.title(item) + tag, ItemText.color(item), 0.4, 30)
			"raven_hit":
				_float_text(e["amount"].format(), Color(0.75, 0.7, 1), 0.7, 30)
			"wolf_bite":
				_float_text(e["amount"].format(), Color(0.9, 0.8, 0.6), 0.6, 30)
			"summon":
				_float_text("¡%s!" % SUMMON_NAMES[e["kind"]], Color(0.8, 0.9, 1), 0.3, 36)
			"ullr_hit":
				_float_text(e["amount"].format() + " ➶", Color(0.6, 1, 0.9), 0.6, 40)
			"thor_hit":
				_float_text(e["amount"].format() + " ϟ", Color(0.7, 0.8, 1), 0.65, 44)
				_shake()
			"frozen":
				_float_text("¡Congelado!", Color(0.6, 0.9, 1), 0.65, 36)
			"dodged":
				_float_text("Esquiva", Color(0.7, 0.9, 1), 0.15, 32)
			"death":
				_float_text("Caída: fase %d" % e["phase"], Color(1, 0.3, 0.3), 0.3, 44)


## Mapea BigNum a 0–1 sin desbordar con números enormes.
func _safe_ratio(value: BigNum, total: BigNum) -> float:
	if not total.is_greater_than(BigNum.new()):
		return 0.0
	return clampf(value.div(total).to_float(), 0.0, 1.0)


func _on_arena_input(event: InputEvent) -> void:
	# shortcut: solo clic/toque emulado como ratón (un dedo); multitáctil cuando haga falta.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()


func _place_sprite(rect: TextureRect, tex: Texture2D, left: float) -> void:
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.anchor_left = left
	rect.anchor_right = left + 0.38
	rect.anchor_top = 0.2
	rect.anchor_bottom = 0.98
	rect.mouse_filter = MOUSE_FILTER_IGNORE
	_arena.add_child(rect)


func _place_bar(bar: ProgressBar, left: float, color: Color) -> void:
	bar.anchor_left = left
	bar.anchor_right = left + 0.42
	bar.offset_top = 16
	bar.offset_bottom = 44
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	_arena.add_child(bar)


func _float_text(text: String, color: Color, x: float, font_size := 34) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.position = Vector2(
		_arena.size.x * x + randf_range(-30, 30), _arena.size.y * 0.45 + randf_range(-20, 20)
	)
	_arena.add_child(label)
	var tween := label.create_tween()
	tween.set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 120, 0.8)
	tween.tween_property(label, "modulate:a", 0.0, 0.8)
	tween.chain().tween_callback(label.queue_free)


func _shake() -> void:
	if _enemy_home == Vector2.ZERO:
		_enemy_home = _enemy.position
	var tween := _enemy.create_tween()
	for offset in [Vector2(12, 0), Vector2(-10, 4), Vector2(6, -3), Vector2.ZERO]:
		tween.tween_property(_enemy, "position", _enemy_home + offset, 0.04)
