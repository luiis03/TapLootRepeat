# gdlint: disable=max-public-methods
# (Balance es la fachada de todas las tablas de equilibrio; cada consulta es un método)
class_name Balance
extends RefCounted
## Fórmulas de equilibrio. Todos los números salen de data/*.json (generados de balance/*.csv).

const DATA_DIR := "res://data/"
const SLOTS: Array[String] = ["bow", "hood", "cape", "bracers", "boots", "amulet"]

var _params := {}
var _upgrades := {}
var _upgrade_ids: Array[String] = []
var _talents := {}
var _talent_ids: Array[String] = []
var _rarities := {}
var _rarity_ids: Array[String] = []
var _stats := {}
var _stat_ids: Array[String] = []
var _zones: Array[Dictionary] = []


## Filas tal como salen del JSON: params {key, value}, upgrades {id, per_level, base_cost,
## cost_growth}, talents {id, per_level, max_level}, rarities, stats y zones (ver balance/*.csv).
func _init(
	params: Array,
	upgrades: Array,
	talents: Array,
	rarities: Array = [],
	stats: Array = [],
	zones: Array = []
) -> void:
	for row: Dictionary in params:
		_params[row["key"]] = float(row["value"])
	for row: Dictionary in upgrades:
		_upgrades[row["id"]] = row
		_upgrade_ids.append(row["id"])
	for row: Dictionary in talents:
		_talents[row["id"]] = row
		_talent_ids.append(row["id"])
	for row: Dictionary in rarities:
		_rarities[row["id"]] = row
		_rarity_ids.append(row["id"])
	for row: Dictionary in stats:
		_stats[row["id"]] = row
		_stat_ids.append(row["id"])
	for row: Dictionary in zones:
		_zones.append(row)


static func load_default() -> Balance:
	return Balance.new(
		_read("params"),
		_read("upgrades"),
		_read("talents"),
		_read("rarities"),
		_read("stats"),
		_read("zones")
	)


static func _read(table: String) -> Array:
	var text := FileAccess.get_file_as_string(DATA_DIR + table + ".json")
	var data: Variant = JSON.parse_string(text)
	if data is Array:
		return data
	push_error("Balance: no se pudo leer %s%s.json" % [DATA_DIR, table])
	return []


func param(key: String) -> float:
	if not _params.has(key):
		push_error("Balance: parámetro desconocido '%s'" % key)
		return 0.0
	return _params[key]


func enemies_in_phase(phase: int) -> int:
	return mini(5 + phase / 2, 10)


func enemy_hp(phase: int) -> BigNum:
	return _grow("enemy_hp_base", "enemy_hp_growth", phase)


func enemy_damage(phase: int) -> BigNum:
	return _grow("enemy_dmg_base", "enemy_dmg_growth", phase)


func enemy_gold(phase: int) -> BigNum:
	return _grow("enemy_gold_base", "enemy_gold_growth", phase)


func boss_hp(phase: int) -> BigNum:
	return enemy_hp(phase).mul(BigNum.from_float(float(zone(phase).get("boss_hp_mult", 1.0))))


func boss_gold(phase: int) -> BigNum:
	return enemy_gold(phase).mul(BigNum.from_float(float(zone(phase).get("boss_gold_mult", 1.0))))


## Zona (0–3) de una fase. Tras la fase 40 las zonas del Acto 1 se repiten hasta el Acto 2.
func zone_index(phase: int) -> int:
	if _zones.is_empty():
		return 0
	return ((phase - 1) / 10) % _zones.size()


## Fila de zones.csv: id, boss, boss_hp_mult, boss_gold_mult y mecánicas (bell, weak, thorns,
## heal).
func zone(phase: int) -> Dictionary:
	return _zones[zone_index(phase)] if not _zones.is_empty() else {}


## La fase cuyo jefe cierra el acto (el Espantapájaros).
func is_act_boss_phase(phase: int) -> bool:
	return is_boss_phase(phase) and zone_index(phase) == _zones.size() - 1


func is_boss_phase(phase: int) -> bool:
	return phase % 10 == 0


func zone_start(phase: int) -> int:
	return 10 * ((phase - 1) / 10) + 1


func upgrade_ids() -> Array[String]:
	return _upgrade_ids.duplicate()


## per_level · nivel; las mejoras con hito (milestone) se multiplican cada N niveles para que
## el daño y la vida sigan el crecimiento exponencial de los enemigos.
func upgrade_bonus(id: String, level: int) -> float:
	var bonus := _row(_upgrades, id, "per_level") * level
	if _upgrades.has(id) and _upgrades[id].get("milestone", false):
		var every := int(param("upgrade_milestone_every"))
		bonus *= pow(param("upgrade_milestone_mult"), level / every)
	return minf(bonus, 1e300)  # niveles absurdos: sin infinitos que rompan BigNum


func upgrade_cost(id: String, level: int) -> BigNum:
	var base := BigNum.from_float(_row(_upgrades, id, "base_cost"))
	return base.mul(BigNum.from_float(_row(_upgrades, id, "cost_growth")).power(level))


func talent_ids() -> Array[String]:
	return _talent_ids.duplicate()


func talent_max_level(id: String) -> int:
	return int(_row(_talents, id, "max_level"))


func talent_cost(level: int) -> int:
	return level + 1


func talent_bonus(id: String, level: int) -> float:
	return _row(_talents, id, "per_level") * level


func seeds_for(max_phase: int) -> int:
	return max_phase * max_phase / 10


func slot_ids() -> Array[String]:
	return SLOTS.duplicate()


## De peor a mejor: tosco, tallado, rúnico, saga, divino.
func rarity_ids() -> Array[String]:
	return _rarity_ids.duplicate()


func rarity(id: String) -> Dictionary:
	return _rarities.get(id, {})


func rarity_index(id: String) -> int:
	return _rarity_ids.find(id)


func stat_ids() -> Array[String]:
	return _stat_ids.duplicate()


func stat(id: String) -> Dictionary:
	return _stats.get(id, {})


func stat_ids_for_slot(slot: String) -> Array[String]:
	var ids: Array[String] = []
	for id in _stat_ids:
		if slot in str(_stats[id]["slots"]).split("|"):
			ids.append(id)
	return ids


## Tope de la suma de un atributo en el equipo; 0 en la tabla = sin tope.
func stat_cap(id: String) -> float:
	var cap := _row(_stats, id, "cap")
	return cap if cap > 0.0 else INF


## s(nivel) = 1 + crecimiento·(nivel − 1) para los atributos que escalan; 1 para el resto.
func stat_level_mult(id: String, level: int) -> float:
	if not stat(id).get("scales", false):
		return 1.0
	return 1.0 + param("stat_phase_growth") * (level - 1)


## base · growth^(fase − 1)
func _grow(base_key: String, growth_key: String, phase: int) -> BigNum:
	var growth := BigNum.from_float(param(growth_key)).power(phase - 1)
	return BigNum.from_float(param(base_key)).mul(growth)


func _row(table: Dictionary, id: String, column: String) -> float:
	if not table.has(id):
		push_error("Balance: id desconocido '%s'" % id)
		return 0.0
	return float(table[id][column])
