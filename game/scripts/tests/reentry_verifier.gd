extends Node

## Drive the same course twice using player inputs at 60 Hz. Never move a gate
## or the rider to manufacture a collision, pickup or finish.

const Race = preload("res://scripts/modes/reentry.gd")
const PAD := 4
const MAX_FRAMES := 120 * 60

var _race: Race
var _checks: Array[Dictionary] = []
var _runs: Array[Dictionary] = []
var _passed := 0


func run(main: Node) -> void:
	GameData.score = 590
	GameData.owned_upgrades["twin_jet"] = true
	var before := GameData.snapshot_persisted_campaign_state()
	var progress := GameData.snapshot_modern_campaign_progress()
	var saved := _save_hash()
	SeatInput.assign_seat_device(0, PAD, true)
	await _steps(5)
	if await _launch(main):
		await _test_controls()
		await _compare_runs()
	_check("return to title", main.get("_active_scene") == null and not SeatInput.gameplay_active)
	_check("campaign preserved", GameData.snapshot_persisted_campaign_state() == before
		and GameData.snapshot_modern_campaign_progress() == progress)
	_check("save file unchanged", _save_hash() == saved)
	_finish()


func _save_hash() -> String:
	var path := GameData.save_path
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""


func _compare_runs() -> void:
	var passive := {"min_bumps": 1, "min_rings": 1, "min_seconds": Race.TARGET}
	if not await _drive(false, passive):
		return
	var first_best := _race.best_time
	_check("coasting hits a crate", _race.crashes >= passive.min_bumps)
	_check("coasting collects a ring", _race.rings >= passive.min_rings)
	_check("coasting misses express", _race.clock >= passive.min_seconds)
	_check("first result recorded", is_equal_approx(first_best, _race.clock))
	var active := {"max_bumps": _race.crashes - 1, "min_rings": _race.rings + 1,
		"under_seconds": Race.TARGET}
	_tap(JOY_BUTTON_A)
	await _steps(4)
	_check("retry keeps personal best", _reset_ok() and _race.best_time == first_best)
	if not await _drive(true, active):
		return
	_check("collect more rings", _race.rings >= active.min_rings)
	_check("avoid more collisions", _race.crashes <= active.max_bumps)
	_check("beat passive time", _race.clock < first_best)
	_check("earn express", _race.clock < active.under_seconds)
	_check("faster time recorded", is_equal_approx(_race.best_time, _race.clock))
	_tap(JOY_BUTTON_DPAD_DOWN)
	_tap(JOY_BUTTON_A)
	await _steps(4)


func _launch(main: Node) -> bool:
	for target in ["ModeSelectBtn", "ReentryBtn"]:
		for i in 10:
			var focus := get_viewport().gui_get_focus_owner()
			if focus and focus.name == target:
				break
			_tap(JOY_BUTTON_DPAD_DOWN)
			await _steps(2)
		var current := get_viewport().gui_get_focus_owner()
		var found: bool = current != null and current.name == target
		_check("navigate to " + target, found)
		if not found:
			return false
		_tap(JOY_BUTTON_A)
		await _steps(4)
	_race = main.get("_active_scene") as Race
	_check("ready at the start", _race != null and _reset_ok())
	if not _race:
		return false
	# A failed dynamic view load can otherwise leave a playable, blank track.
	var track := false
	for child in _race.get_children():
		var script := child.get_script() as Script
		if script and script.resource_path == "res://scripts/modes/reentry_view.gd":
			track = script.can_instantiate()
	_check("track renderer attached", track)
	return true


func _reset_ok() -> bool:
	return (_race.state == Race.State.READY and _race.clock == 0 and _race.distance == 0
		and _race.rings == 0 and _race.crashes == 0 and _race.lift == 0
		and _race.speed == 0 and _race.rider_x == 0)


func _test_controls() -> void:
	_tap(JOY_BUTTON_A)
	await _steps(45)
	var speed := _race.speed
	_check("pad accelerates", _race.state == Race.State.RACING and speed > 0)
	_pad(JOY_BUTTON_B, true)
	await _steps(15)
	_pad(JOY_BUTTON_B, false)
	_check("brake slows rider", _race.speed < speed)
	_tap(JOY_BUTTON_START)
	var at := _race.distance
	var elapsed := _race.clock
	await _steps(30)
	_check("pause freezes race", _race.state == Race.State.PAUSED
		and _race.distance == at and _race.clock == elapsed)
	_tap(JOY_BUTTON_A)
	await _steps(8)
	_check("resume advances clock", _race.state == Race.State.RACING and _race.clock > elapsed)
	_key(KEY_SPACE, true)
	await _steps(6)
	_key(KEY_SPACE, false)
	_check("jump lifts rider", _race.lift > 0)
	_tap(JOY_BUTTON_START)
	_tap(JOY_BUTTON_DPAD_DOWN)
	_tap(JOY_BUTTON_A)
	await _steps(4)
	_check("retry from pause", _reset_ok() and _race.best_time == 0)


func _drive(steer: bool, thresholds: Dictionary) -> bool:
	var label := "steering" if steer else "coasting"
	if steer:
		_key(KEY_SPACE, true)
		await _steps(1)
		_key(KEY_SPACE, false)
	else:
		_tap(JOY_BUTTON_A)
	var cleared := false
	var last_crate := -1.0
	var crate_x := 0.0
	for i in MAX_FRAMES:
		if _race.state == Race.State.FINISHED:
			break
		if steer:
			_key(KEY_SPACE, false)
			var offset := 0.0
			var target := INF
			for gate in _race.gates:
				var gap: float = gate.z - _race.distance
				if gap <= 0:
					continue
				if gate.kind in ["ring", "ramp"] and gap < target:
					target = gap
					offset = gate.x - _race.rider_x
				# Stay grounded to catch ramps unless a crate blocks this lane.
				if (gate.kind == "crate" and gate.z != last_crate and _race.lift == 0
						and absf(gate.x - _race.rider_x) < 0.30
						and gap <= maxf(3, _race.speed * 0.32)):
					_key(KEY_SPACE, true)
					last_crate = gate.z
					crate_x = gate.x
			_key(KEY_A, offset < -0.035)
			_key(KEY_D, offset > 0.035)
		var previous := _race.distance
		var crashes := _race.crashes
		await _steps(1)
		if (previous < last_crate and _race.distance >= last_crate
				and absf(crate_x - _race.rider_x) < 0.30 and _race.lift > 0
				and _race.crashes == crashes):
			cleared = true
	for key in [KEY_SPACE, KEY_A, KEY_D]:
		_key(key, false)
	if steer:
		_check("jump over a crate in the same lane", cleared)
	_runs.append({"strategy": label, "seconds": _race.clock, "rings": _race.rings,
		"bumps": _race.crashes, "distance": _race.distance, "thresholds": thresholds})
	var finished := _race.state == Race.State.FINISHED and _race.distance >= 1800
	_check(label + " finishes 1800 m", finished and _race.clock > 0)
	return finished


func _key(code: Key, down: bool) -> void:
	if Input.is_key_pressed(code) == down:
		return
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _steps(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _pad(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = PAD
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(button: JoyButton) -> void:
	_pad(button, true)
	_pad(button, false)


func _check(label: String, ok: bool) -> void:
	_checks.append({"name": label, "passed": ok})
	_passed += int(ok)
	print("[REENTRY-VERIFY] ", "PASS " if ok else "FAIL ", label)


func _finish() -> void:
	var ok := _passed == _checks.size()
	var report := {
		"suite": "reentry_verifier", "passed": ok,
		"checks_passed": _passed, "checks_total": _checks.size(),
		"checks": _checks, "runs": _runs
	}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--receipt-out="):
			var output := arg.trim_prefix("--receipt-out=")
			DirAccess.make_dir_recursive_absolute(output.get_base_dir())
			var file := FileAccess.open(output, FileAccess.WRITE)
			if file:
				file.store_string(JSON.stringify(report, "\t") + "\n")
			else:
				ok = false
	var result := "ALL CHECKS PASSED" if ok else "FAILED"
	print("[REENTRY-VERIFY] ", result, " ", _passed, "/", _checks.size())
	get_tree().quit(0 if ok else 1)
