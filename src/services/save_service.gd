class_name SaveService
extends RefCounted
## Guardado local de la partida en JSON versionado. Solo guarda el estado del juego:
## ningún dato personal (requisito de privacidad del autor).

## v2 (hito 2): equipo e inventario. Las v1 se cargan sin el arco del hito 1.
## v3 (hito 3): estado de los generadores de azar y hora del último guardado.
const VERSION := 3
const MIN_VERSION := 1

var _path: String


func _init(path: String = "user://save.json") -> void:
	_path = path


## Escribe en un temporal y lo renombra, para no dejar nunca una partida a medias.
## Apunta la hora para calcular el progreso sin conexión al volver.
func save(state: GameState) -> bool:
	# anti-trampas básico: si el reloj se atrasó, se conserva la hora más alta; adelantarlo y
	# volver atrás no da más horas sin conexión hasta que el tiempo real la alcance
	state.last_seen = maxi(state.last_seen, int(Time.get_unix_time_from_system()))
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	var tmp := _path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo guardar en %s" % tmp)
		return false
	file.store_string(JSON.stringify({"version": VERSION, "state": state.to_dict()}))
	file.close()
	return DirAccess.rename_absolute(tmp, _path) == OK


## Sin partida da una nueva. Una partida ilegible se aparta a save.bad.json (no se borra)
## y se empieza de cero.
func load_state() -> GameState:
	if not FileAccess.file_exists(_path):
		return _new_game()
	var json := JSON.new()
	var parsed := json.parse(FileAccess.get_file_as_string(_path)) == OK
	var data: Variant = json.data if parsed else null
	if (
		data is Dictionary
		and int(data.get("version", 0)) >= MIN_VERSION
		and int(data.get("version", 0)) <= VERSION
		and data.get("state") is Dictionary
	):
		return GameState.from_dict(data["state"])
	push_warning("Partida ilegible; se aparta y se empieza de nuevo")
	DirAccess.rename_absolute(_path, _path.get_basename() + ".bad.json")
	return _new_game()


func _new_game() -> GameState:
	var state := GameState.new()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	state.rng_seed = rng.randi()
	return state
