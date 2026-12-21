extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	failed = failed or not ok
	print("[GHOST] ", "PASS " if ok else "FAIL ", label)


func _run() -> void:
	var data := root.get_node("GameData")
	if data.is_player_save() or FileAccess.file_exists(data.save_path):
		quit(2)
		return
	var race = load("res://scripts/modes/reentry.gd").new()
	root.add_child(race)
	var ghost = race.ghost
	_check(race.best_time > 30 and race.best_time < 42, "Restart reloads express run")
	if failed:
		quit(1)
		return
	var digest := FileAccess.get_sha256(ghost.path)
	var input := InputEventKey.new()
	input.pressed = true
	input.keycode = KEY_G
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	Input.action_release("jump")
	var steered := false
	for tick in 360:
		await physics_frame
		if ghost.sample().y < -0.4:
			steered = true
	_check(ghost.sample().x > 0 and steered, "Recorded steering on fresh run")
	var s1: float = ghost.split_time(600.0)
	var s2: float = ghost.split_time(1200.0)
	_check(
		s1 > 8.0 and s2 > s1 and s2 < race.best_time and ghost.split_time(9999.0) == 0.0,
		"Ghost split times recorded in order"
	)
	race._unhandled_input(input)
	_check(ghost.sample() == Vector3.ZERO, "Hide ghost")
	race._unhandled_input(input)
	_check(ghost.sample().x > 0 and not ghost.promote(), "Incomplete run ignored")
	var seats := root.get_node("SeatInput")
	seats.assign_seat_device(0, 7, true)
	for pressed in [true, false]:
		var pad_y := InputEventJoypadButton.new()
		pad_y.device = 7
		pad_y.button_index = JOY_BUTTON_Y
		pad_y.pressed = pressed
		Input.parse_input_event(pad_y)
		Input.flush_buffered_events()
	_check(ghost.sample() == Vector3.ZERO, "Gamepad Y toggles ghost off")
	for pressed in [true, false]:
		var pad_y := InputEventJoypadButton.new()
		pad_y.device = 7
		pad_y.button_index = JOY_BUTTON_Y
		pad_y.pressed = pressed
		Input.parse_input_event(pad_y)
		Input.flush_buffered_events()
	_check(ghost.sample().x > 0, "Gamepad Y toggles ghost back on")
	seats.unassign_seat(0)
	_check(FileAccess.get_sha256(ghost.path) == digest, "Best survives")
	ghost.attempt = ghost.frames.duplicate()
	race.clock = race.best_time - 1e-10
	race._cross({"kind": "finish", "x": 0.0})
	_check(
		not ghost.is_record() and race.saved and FileAccess.get_sha256(ghost.path) == digest,
		"Identical tick count is a tie after reload"
	)
	var original := FileAccess.get_file_as_bytes(ghost.path)
	for index in [0, 4, 8, 12, 16]:
		var changed := original.duplicate()
		changed.encode_u32(index, 0xffffffff)
		_reject(ghost, changed, "Bad field %d" % index)
	_reject(ghost, original.slice(0, 36), "Partial frame")
	_reject(ghost, original.slice(0, -12), "Missing finish")
	_check(not FileAccess.file_exists(data.save_path), "No campaign created")
	race.queue_free()
	await process_frame
	if not failed:
		print("[GHOST] ALL CHECKS PASSED")
	quit(1 if failed else 0)


func _reject(ghost, bytes: PackedByteArray, label: String) -> void:
	var file := FileAccess.create_temp(FileAccess.READ_WRITE, "ghost", "bin")
	file.store_buffer(bytes)
	file.flush()
	_check(ghost.read_best(file.get_path_absolute()).is_empty(), label)
