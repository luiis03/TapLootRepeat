extends GutTest

const DIR := "user://test_saves"
const PATH := DIR + "/save.json"


func after_each() -> void:
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))
	DirAccess.remove_absolute(DIR)


func _write_raw(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_round_trip_keeps_phase_gold_and_talents() -> void:
	var service := SaveService.new(PATH)
	var state := GameState.new()
	state.phase = 23
	state.gold = BigNum.from_string("1.5e400")
	state.talents = {"tap": 3}
	assert_true(service.save(state))
	state.phase = 24
	assert_true(service.save(state), "sobrescribe una partida existente")
	var loaded := service.load_state()
	assert_eq(loaded.phase, 24)
	assert_eq(str(loaded.gold), "1.5e400")
	assert_eq(loaded.talent("tap"), 3)
	assert_false(FileAccess.file_exists(PATH + ".tmp"))


func test_missing_file_gives_new_game_with_random_seed() -> void:
	var loaded := SaveService.new(PATH).load_state()
	assert_eq(loaded.phase, 1)
	assert_ne(loaded.rng_seed, 0)


func test_garbage_is_moved_aside_and_gives_new_game() -> void:
	_write_raw("{no json")
	var loaded := SaveService.new(PATH).load_state()
	assert_eq(loaded.phase, 1)
	assert_true(FileAccess.file_exists(DIR + "/save.bad.json"))
	assert_false(FileAccess.file_exists(PATH))


func test_unknown_version_is_moved_aside() -> void:
	_write_raw(JSON.stringify({"version": 99, "state": {"phase": 50}}))
	var loaded := SaveService.new(PATH).load_state()
	assert_eq(loaded.phase, 1)
	assert_true(FileAccess.file_exists(DIR + "/save.bad.json"))


func test_state_that_is_not_a_dictionary_is_moved_aside() -> void:
	_write_raw(JSON.stringify({"version": 1, "state": [1, 2]}))
	assert_eq(SaveService.new(PATH).load_state().phase, 1)
	assert_true(FileAccess.file_exists(DIR + "/save.bad.json"))


func test_version_1_save_loads_without_the_old_bow() -> void:
	_write_raw(JSON.stringify({"version": 1, "state": {"phase": 12, "bow_pct": 30.0}}))
	var loaded := SaveService.new(PATH).load_state()
	assert_eq(loaded.phase, 12)
	assert_true(loaded.equipped.is_empty())
	assert_false(FileAccess.file_exists(DIR + "/save.bad.json"))


func test_save_keeps_a_later_last_seen_when_the_clock_goes_back() -> void:
	var state := GameState.new()
	var future := int(Time.get_unix_time_from_system()) + 8 * 3600
	state.last_seen = future
	SaveService.new(PATH).save(state)
	assert_eq(state.last_seen, future)


func test_saved_file_is_version_3_and_stamps_the_time() -> void:
	var state := GameState.new()
	SaveService.new(PATH).save(state)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	assert_eq(int(data["version"]), 3)
	assert_almost_eq(state.last_seen, int(Time.get_unix_time_from_system()), 5)
	assert_eq(int(data["state"]["last_seen"]), state.last_seen)
