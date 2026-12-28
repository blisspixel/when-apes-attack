extends SceneTree
## Drive the real title, Controls and seat router with synthetic events in a fresh profile.

const PAD := 4
const OTHER := 7
const SPARE := 9
const MOVE := [0.12, 0.22, 0.35]
const AIM := [0.20, 0.35, 0.48]

var main: Node
var data: Node
var seats: Node
var failed := false
var diag: Node


func _initialize() -> void:
	_run.call_deferred()
	create_timer(60, true, false, true).timeout.connect(func(): quit(2))


func _check(ok: bool, label: String) -> void:
	print("[PADS] ", "PASS " if ok else "FAIL ", label)
	failed = failed or not ok


func _event(code: int, down: bool, device := -1) -> void:
	if device < 0:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = down
		Input.parse_input_event(key)
	else:
		var button := InputEventJoypadButton.new()
		button.device = device
		button.button_index = code
		button.pressed = down
		Input.parse_input_event(button)
	Input.flush_buffered_events()


func _tap(code: int, device := -1) -> void:
	_event(code, true, device)
	await process_frame
	_event(code, false, device)
	for frame in 3:
		await process_frame


func _focused(id: String) -> bool:
	var owner := root.gui_get_focus_owner()
	return owner and owner.is_visible_in_tree() and owner.name == id


func _choose(id: String) -> bool:
	for step in 12:
		if _focused(id):
			await _tap(KEY_ENTER)
			return true
		await _tap(KEY_DOWN)
	_check(false, "Reach " + id)
	return false


func _axis(axis: int, value: float, device := PAD) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _open() -> bool:
	if not await _choose("PadDiagBtn"):
		return false
	diag = main._sub_panel.find_child("PadDiagnosticsView", true, false)
	return diag != null and _focused("PadDiagZoneBtn")


func _snap() -> Dictionary:
	return diag.get_diagnostics_snapshot(3)


func _seat(idx := 0) -> Dictionary:
	return _snap().seats[idx]


func _hashes() -> Array:
	var hashes := []
	for ext in ["", ".tmp", ".bak", ".ghost"]:
		var path: String = data.save_path + ext
		hashes.append(FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "")
	return hashes


func _sweep() -> Array:
	var samples := []
	for step in [0.0, -0.001, 0.001]:
		for sign_x in [-1, 1]:
			var profile: int = _snap().profile_index
			var x: float = sign_x * (MOVE[profile] + step)
			var y: float = sign_x * (AIM[profile] + step)
			_axis(JOY_AXIS_LEFT_X, x)
			_axis(JOY_AXIS_LEFT_Y, 0.95)
			_axis(JOY_AXIS_RIGHT_Y, y)
			_axis(JOY_AXIS_TRIGGER_LEFT, 0.35 + step)
			_axis(JOY_AXIS_TRIGGER_RIGHT, 0.35 + step)
			var s := _seat()
			var ok: bool = (
				s.left.is_equal_approx(Vector2(x, 0.95))
				and s.right.is_equal_approx(Vector2(0, y))
				and is_equal_approx(s.move, x if step >= 0.0 else 0.0)
				and s.aim.is_equal_approx(Vector2(0, y) if step > 0.0 else Vector2.ZERO)
				and s.dash == (step > 0.0) and s.fire == (step > 0.0)
			)
			_check(ok, "Profile %d direction %d offset %.3f" % [profile, sign_x, step])
			s.erase("peaks")
			samples.append(s)
	return samples


func _boundaries() -> void:
	var initial: int = data.stick_profile
	_check(
		is_equal_approx(_seat().left.x, 0.16) and _seat().move == 0.0,
		"Resting drift from the title survives entry"
	)
	await _tap(KEY_ENTER)
	await _tap(KEY_ENTER)
	_check(
		is_equal_approx(_seat().move, 0.16) and seats.get_seat_move_x(0) == 0,
		"Preview refilters a stationary stick without changing live movement"
	)
	await _tap(KEY_ENTER)
	_axis(JOY_AXIS_LEFT_X, 0)
	var samples := []
	for round_index in 2:
		var trace := []
		for i in 3:
			trace.append_array(_sweep())
			await _tap(KEY_ENTER)
		if round_index == 0:
			samples = trace
		else:
			_check(trace == samples, "Same signed sweep produces identical input and output")
	_check(data.stick_profile == initial and not _snap().changed, "Cycle wraps locally")
	for axis in 6:
		_axis(axis, 0)
	_check(_seat().move == 0 and _seat().aim == Vector2.ZERO and not _seat().fire, "Rest")
	_axis(JOY_AXIS_RIGHT_X, 0.26)
	_axis(JOY_AXIS_RIGHT_Y, -0.26)
	_check(_seat().aim == Vector2(0.26, -0.26), "Diagonal exceeds radial aim threshold")
	_axis(JOY_AXIS_LEFT_X, -1.5)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.2)
	_axis(JOY_AXIS_TRIGGER_LEFT, -0.2)
	_check(_seat().move == -1 and _seat().rt == 1 and _seat().lt == 0, "Clamp overshoot")
	for axis in 6:
		_axis(axis, 0)
	_check(
		_seat().peaks[0] == 1 and _seat().peaks[3] == 1 and _seat(1).peaks.max() == 0,
		"Peak travel survives neutral, isolated by seat"
	)
	_check(
		seats.axis_sample(JOY_AXIS_LEFT_X, NAN) == 0
		and seats.axis_sample(JOY_AXIS_TRIGGER_LEFT, INF) == 0,
		"Non-finite samples stay neutral"
	)


func _isolation() -> void:
	var resting := _snap()
	_axis(JOY_AXIS_LEFT_X, 1, SPARE)
	for dev in [SPARE, OTHER, PAD]:
		for button in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]:
			await _tap(button, dev)
	_check(_focused("PadDiagZoneBtn") and _snap() == resting, "Testing cannot navigate")
	_event(KEY_SPACE, true)
	_event(JOY_BUTTON_A, true, PAD)
	_event(KEY_SPACE, false)
	_event(KEY_I, true)
	_check(_seat().hover and _seat(1).hover, "Two seats and overlapping Jump inputs")
	_event(JOY_BUTTON_A, false, PAD)
	_event(KEY_I, false)
	_check(not _seat().hover and not _seat(1).hover and not _snap().changed, "Hold release")
	await _tap(JOY_BUTTON_BACK, PAD)
	await _tap(JOY_BUTTON_DPAD_DOWN, SPARE)
	await _tap(JOY_BUTTON_A, OTHER)
	await _tap(JOY_BUTTON_B, OTHER)
	_check(_snap().menu and _focused("PadDiagZoneBtn") and not _snap().changed, "P1 menu")
	await _tap(JOY_BUTTON_DPAD_DOWN, PAD)
	await _tap(JOY_BUTTON_A, PAD)
	_check(
		_focused("PadDiagHoverBtn") and _seat().hover_mode == "Tap"
		and _seat(1).hover_mode == "Hold" and not data.controls.toggle[0],
		"Pad navigates to local Tap preview"
	)
	await _tap(JOY_BUTTON_BACK, PAD)
	await _tap(JOY_BUTTON_A, PAD)
	_check(_seat().hover, "Tap latches on release")
	await _tap(KEY_W)
	_check(not _seat().hover, "Fixed W shortcut unlatches")
	_axis(JOY_AXIS_LEFT_X, -0.8)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.8, OTHER)
	await _tap(JOY_BUTTON_A, PAD)
	await _tap(JOY_BUTTON_BACK, PAD)
	seats._on_joy_connection_changed(PAD, false)
	var s := _seat()
	_check(
		not s.assigned and not s.hover and not _snap().menu and s.peaks.max() == 0
		and s.move == 0 and _seat(1).dash and seats.get_seat_device(1) == OTHER,
		"Disconnect clears one seat and keeps P2"
	)
	await _tap(KEY_SPACE)
	_check(_seat().hover, "Keyboard fallback")
	seats._on_joy_connection_changed(PAD, true)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0, OTHER)
	_check(_seat().assigned and not _seat().hover, "Reconnect starts neutral")
	await _choose("PadDiagZoneBtn")
	_event(KEY_W, true)
	await _choose("PadDiagUndoBtn")
	_check(
		not _snap().changed and _seat().hover_mode == "Hold" and _seat().hover,
		"Undo resets both settings while preserving held keys"
	)
	_event(KEY_W, false)
	await _choose("PadDiagZoneBtn")
	await _tap(KEY_ESCAPE)
	_check(_focused("PadDiagBtn") and data.stick_profile == 1, "Escape discards preview")
	_check(_hashes() == ["", "", "", ""], "Testing and Undo never create a save")


func _save_preview() -> void:
	if not await _open():
		_check(false, "Reopen tester")
		return
	await _choose("PadDiagZoneBtn")
	await _choose("PadDiagHoverBtn")
	await _tap(JOY_BUTTON_BACK, PAD)
	await _tap(JOY_BUTTON_DPAD_DOWN, PAD)
	await _tap(JOY_BUTTON_DPAD_DOWN, PAD)
	await _tap(JOY_BUTTON_A, OTHER)
	await _tap(JOY_BUTTON_A, SPARE)
	_check(_focused("PadDiagSaveBtn") and _hashes()[0] == "", "Only P1 may confirm Save")
	await _tap(JOY_BUTTON_BACK, PAD)
	var previous: String = data.last_save_load_status
	data.last_save_load_status = "unsupported_format"
	await _choose("PadDiagSaveBtn")
	_check(
		_snap().changed and _hashes() == ["", "", "", ""]
		and data.stick_profile == 1 and data.controls.toggle == [false, false]
		and root.gui_get_focus_owner().get_node("Detail").text.contains("Could not save"),
		"Protected save rolls back both settings and retains preview"
	)
	data.last_save_load_status = previous
	await _tap(KEY_ENTER)
	var cfg := ConfigFile.new()
	_check(
		cfg.load(data.save_path) == OK and cfg.get_value("settings", "stick_profile") == 2
		and cfg.get_value("controls", "hover_0") and not cfg.get_value("controls", "hover_1")
		and data.stick_profile == 2 and data.controls.toggle == [true, false]
		and not _snap().changed,
		"Explicit Save commits both settings"
	)
	var before := _hashes()
	await _tap(KEY_ENTER)
	await _choose("PadDiagZoneBtn")
	await _choose("PadDiagHoverBtn")
	await _choose("PadDiagBackBtn")
	_check(_hashes() == before and _focused("PadDiagBtn"), "No-op Save and Back keep bytes")
	if not await _open():
		_check(false, "Reopen after save")
		return
	_check(
		_snap().profile_index == 2 and _seat().hover_mode == "Tap" and not _seat().hover,
		"Fresh tester loads saved settings with no stale input"
	)
	await _tap(JOY_BUTTON_BACK, PAD)
	await _tap(JOY_BUTTON_B, PAD)
	_check(_focused("PadDiagBtn"), "P1 menu B exits to Controls")


func _remap() -> void:
	await _choose("Layout2")
	await _choose("Action2")
	await _tap(JOY_BUTTON_X, PAD)
	await _tap(KEY_ESCAPE)
	await _choose("Layout0")
	await _choose("Action2")
	await _tap(KEY_F)
	await _tap(KEY_ESCAPE)
	_check(data.controls.pad(2) == "X" and data.controls.key(2) == "F", "Native remaps")
	if not await _open():
		_check(false, "Reopen remapped tester")
		return
	var before := _hashes()
	await _tap(JOY_BUTTON_A, PAD)
	await _tap(KEY_SPACE)
	_check(not _seat().hover and not _snap().changed, "Former Jump bindings stay inert")
	await _tap(KEY_F)
	_check(_seat().hover and not _seat(1).hover, "Remapped keyboard Jump")
	await _tap(JOY_BUTTON_X, PAD)
	_event(JOY_BUTTON_X, true, OTHER)
	_check(not _seat().hover and _seat(1).hover, "Remapped controller Jump on both seats")
	_event(JOY_BUTTON_X, false, OTHER)
	var expected := _sweep()
	await _tap(KEY_ESCAPE)
	seats.register_gameplay_owner(main)
	for sample in expected:
		_axis(JOY_AXIS_LEFT_X, sample.left.x)
		_axis(JOY_AXIS_RIGHT_Y, sample.right.y)
		_axis(JOY_AXIS_TRIGGER_LEFT, sample.lt)
		_axis(JOY_AXIS_TRIGGER_RIGHT, sample.rt)
		_check(
			is_equal_approx(seats.get_seat_move_x(0), sample.move)
			and seats.get_seat_aim_vec(0) == sample.aim
			and seats.is_seat_dash_held(0) == sample.dash
			and seats.is_seat_fire_held(0) == (sample.fire or sample.aim != Vector2.ZERO),
			"Gameplay routing reproduces saved preview"
		)
	_event(JOY_BUTTON_X, true, PAD)
	_check(seats.is_seat_jump_held(0), "Gameplay uses remapped controller")
	_event(JOY_BUTTON_X, false, PAD)
	seats.unregister_gameplay_owner(main)
	_check(_hashes() == before, "Replaying remapped controls preserves saves and backups")


func _run() -> void:
	data = root.get_node("GameData")
	seats = root.get_node("SeatInput")
	if data.is_player_save() or _hashes() != ["", "", "", ""]:
		quit(2)
		return
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seats.assign_seat_device(0, PAD, true)
	seats.assign_seat_device(1, OTHER, true)
	_axis(JOY_AXIS_LEFT_X, 0.16)
	if not await _choose("ControlsBtn") or not await _open():
		quit(1)
		return
	_check(_seat().assigned and _seat(1).assigned and _snap().unassigned == 1, "Title entry")
	await _boundaries()
	await _isolation()
	if not failed:
		await _save_preview()
	if not failed:
		await _remap()
	if not failed:
		print("[PADS] ALL CHECKS PASSED")
	quit(1 if failed else 0)
