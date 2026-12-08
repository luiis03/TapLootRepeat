class_name Balance
extends RefCounted
## Fórmulas de equilibrio. Todos los números salen de data/*.json (generados de balance/*.csv).

const DATA_DIR := "res://data/"

var _params := {}
var _upgrades := {}
var _upgrade_ids: Array[String] = []
var _talents := {}
var _talent_ids: Array[String] = []


## Filas tal como salen del JSON: params {key, value}, upgrades {id, per_level, base_cost,
## cost_growth}, talents {id, per_level, max_level}.
func _init(params: Array, upgrades: Array, talents: Array) -> void:
	for row: Dictionary in params:
		_params[row["key"]] = float(row["value"])
	for row: Dictionary in upgrades:
		_upgrades[row["id"]] = row
		_upgrade_ids.append(row["id"])
	for row: Dictionary in talents:
		_talents[row["id"]] = row
		_talent_ids.append(row["id"])


static func load_default() -> Balance:
	return Balance.new(_read("params"), _read("upgrades"), _read("talents"))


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
	return enemy_hp(phase).mul(BigNum.from_float(param("boss_hp_mult")))


func boss_gold(phase: int) -> BigNum:
	return enemy_gold(phase).mul(BigNum.from_float(param("boss_gold_mult")))


func is_boss_phase(phase: int) -> bool:
	return phase % 10 == 0


func zone_start(phase: int) -> int:
	return 10 * ((phase - 1) / 10) + 1


func upgrade_ids() -> Array[String]:
	return _upgrade_ids.duplicate()


func upgrade_bonus(id: String, level: int) -> float:
	return _row(_upgrades, id, "per_level") * level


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


## base · growth^(fase − 1)
func _grow(base_key: String, growth_key: String, phase: int) -> BigNum:
	var growth := BigNum.from_float(param(growth_key)).power(phase - 1)
	return BigNum.from_float(param(base_key)).mul(growth)


func _row(table: Dictionary, id: String, column: String) -> float:
	if not table.has(id):
		push_error("Balance: id desconocido '%s'" % id)
		return 0.0
	return float(table[id][column])
