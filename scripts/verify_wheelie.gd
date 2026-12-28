extends SceneTree
## Input-only replay through the game menus. Use an empty disposable profile.

const PAD := 4
const OTHER := 5
const COUNT := 100
const BANK := 176
const EARLY := 146
const LATE := 191

var main: Node
var data: Node
var seats: Node
var drill: Node
var failed := false
var clock := 0
var launch_sample := []
var traces := {}
var samples := []


func _initialize() -> void:
	_run.call_deferred()
	create_timer(660, true, false, true).timeout.connect(func(): quit(2))


func _check(ok: bool, label: String) -> void:
	print("[WHEELIE] ", "PASS " if ok else "FAIL ", label)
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


func _profile() -> Array:
	return [
		data.snapshot_modern_campaign_progress(), data.snapshot_persisted_campaign_state(),
		data.weapons.duplicate(true), data.endless_wave, data.endless_overclock_waves,
		data.act_elapsed, data.act_parries, data.act_close_calls, data.act_sockets,
		data.act_team_assists, data.coop_mode, data.andrew_mode,
		FileAccess.get_sha256(data.save_path), FileAccess.get_sha256(data.save_path + ".ghost"),
	]


func _fixture() -> void:
	data.reset_run(1)
	data.score = 7850
	data.bananas = 58
	data.owned_upgrades.twin_jet = true
	data.grant_weapon("shotgun", 4)
	data.act_parries = 7
	data.act_close_calls = 2
	data.act_sockets = 3
	data.act_team_assists = 1
	data.act_elapsed = 34.5
	data.endless_wave = 5
	data.endless_overclock_waves = 2
	data.save_campaign_checkpoint()
	var ghost = load("res://scripts/modes/trial_ghost.gd").new(data.save_path + ".ghost")
	for metre in range(1, 1801):
		ghost.record(metre, 0, 0)
	_check(ghost.promote() and data.has_resumable_checkpoint(), "Scratch Continue and ghost")


func _until(tick: int) -> void:
	while drill.ticks < tick and not drill.stopped:
		await physics_frame


func _controls() -> void:
	_event(KEY_SHIFT, true)
	_event(JOY_BUTTON_LEFT_SHOULDER, true, PAD)
	_event(KEY_D, true)
	_event(KEY_RIGHT, true)
	_event(KEY_SPACE, true)
	await _until(115)
	_check(
		drill.rider.position.is_equal_approx(Vector2(200, 328)) and not drill.rider.attempted
		and data.weapons.pistol.ammo == 101 and not drill.rider.is_jetpacking,
		"Held countdown inputs and alternate actions cannot start a wheelie or move the rider"
	)
	for key in [KEY_SHIFT, KEY_D, KEY_RIGHT, KEY_SPACE]:
		_event(key, false)
	_event(JOY_BUTTON_LEFT_SHOULDER, false, PAD)
	for device in [OTHER, 9]:
		await _tap(JOY_BUTTON_START, device)
		await _tap(JOY_BUTTON_LEFT_SHOULDER, device)
	_check(not drill.stopped and not drill.rider.attempted, "Wrong seats cannot pause or dash")
	await _tap(JOY_BUTTON_START, PAD)
	var mark: int = drill.ticks
	var pos: Vector2 = drill.banana.position
	await _tap(JOY_BUTTON_B, OTHER)
	await _tap(JOY_BUTTON_A, 9)
	_check(
		drill.stopped and drill.ticks == mark and drill.banana.position == pos
		and _focused("ResumeBtn"), "Pause freezes live flight and rejects wrong seats"
	)
	await _tap(JOY_BUTTON_START, PAD)
	_check(not drill.stopped and drill.ticks > mark, "Assigned pad resumes")
	seats._on_joy_connection_changed(PAD, false)
	await _tap(JOY_BUTTON_A, OTHER)
	_check(seats.reassign_mode and drill.stopped, "Disconnect waits for P1")
	await _tap(KEY_ENTER)
	_check(
		not seats.reassign_mode and drill.stopped and _focused("ResumeBtn"),
		"Keyboard takeover leaves the drill paused"
	)
	seats.assign_seat_device(0, PAD, true)
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	_check(_clean_start(), "Pause retry clears the in-flight banana")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_LEFT)
	await _tap(KEY_ENTER)
	_check(_focused("WheelieDrillBtn") and not data.practice_mode, "Leave from a paused count-in")


func _clean_start() -> bool:
	return (
		not drill.stopped and drill.ticks < 20 and drill.result == ""
		and drill.rider.position == Vector2(200, 328) and not drill.rider.attempted
		and drill.rider.get_dash_cooldown() == 0 and drill.rider.jet_fuel == 100
		and data.score == 0 and data.combo == 0 and data.act_parries == 0
		and data.act_close_calls == 0 and not drill.socket.is_socket_powered()
		and root.get_camera_2d() == null and root.canvas_transform == Transform2D.IDENTITY
		and get_nodes_in_group("enemy_bananas").is_empty()
		and get_nodes_in_group("player").size() == 1
		and get_nodes_in_group("power_sockets").size() == 1
		and get_nodes_in_group("enemies").size() == 1
	)


func _attempt(tick: int, pad: bool) -> bool:
	if not _clean_start():
		return false
	await _until(130)
	if not is_instance_valid(drill.banana):
		return false
	var launch := [drill.banana.position, drill.banana.velocity]
	if launch_sample.is_empty():
		launch_sample = launch
	if launch_sample != launch:
		return false
	await _until(tick)
	var sent := Engine.get_physics_frames()
	var device := PAD if pad else -1
	var code: int = data.controls.buttons[3] if pad else data.controls.keys[3]
	_event(code, true, device)
	await physics_frame
	_event(code, false, device)
	await _until(301)
	var win := tick == BANK
	var prefix := "Crown powered" if win else ("Too early" if tick == EARLY else "Too late")
	var trace := [drill.ticks, drill.result, drill.rider.position, drill.rider.jet_fuel]
	var key := "%d/%d" % [tick, int(pad)]
	if not traces.has(key):
		traces[key] = trace
	if win:
		samples.append(sent - clock)
	return (
		drill.result.begins_with(prefix) and drill.stopped and _focused("RetryBtn")
		and drill.rider.attempted and drill.socket.is_socket_powered() == win
		and data.act_parries == int(win) and data.score == 0 and data.stage_kills == 0
		and data.bananas == 0 and drill.ticks <= 300 and traces[key] == trace
	)


func _replays() -> void:
	var direct := []
	for i in 3:
		await _tap(KEY_ENTER)
		drill = main._active_scene
		_check(await _attempt(EARLY, false), "Direct start %d misses early" % (i + 1))
		clock = Engine.get_physics_frames()
		await _tap(KEY_ESCAPE)
		await _tap(KEY_ENTER)
		drill = main._active_scene
		_check(await _attempt(BANK, false), "Re-enter %d banks into the socket" % (i + 1))
		direct.append(samples.pop_back())
		await _tap(KEY_ESCAPE)
	await _tap(KEY_ENTER)
	drill = main._active_scene
	_check(await _attempt(EARLY, true), "Controller early control")
	for i in COUNT:
		var tick: int = [BANK, EARLY, LATE][i % 3]
		clock = Engine.get_physics_frames()
		if i % 2 == 0:
			await _tap(KEY_ENTER)
		else:
			await _tap(JOY_BUTTON_A, PAD)
		if not await _attempt(tick, i % 2 == 1):
			_check(false, "Retry %d at %d got %s at %d" % [i + 1, tick, drill.result, drill.ticks])
			return
		print("[RETRY] ", i + 1, " ", "key" if i % 2 == 0 else "pad", " ", tick,
			" ", drill.ticks, " ", int(drill.socket.is_socket_powered()))
	_check(traces.size() == 6, "100 clean retries reproduce six timing and input traces")
	direct.sort()
	samples.sort()
	print("[TIMING] Direct ", direct, " retry median ", samples[samples.size() >> 1])
	await _tap(KEY_ESCAPE)
	_check(
		_focused("WheelieDrillBtn") and not seats.gameplay_active and not data.practice_mode,
		"Result leaves without an automatic retry"
	)


func _ordinary() -> void:
	# The fixed seed's first Act 1 Bomber throws from a jump. Hold hover
	# to meet it above the floor, then wheelie toward the ordinary socket.
	if not await _choose("StageSelectActBtn_0"):
		return
	var scene: Node = main._active_scene
	var normal := []
	for trial in 3:
		# Let the first throw go by, then use the ordinary pause menu.
		for frame in 1200:
			await physics_frame
			if not get_nodes_in_group("enemy_bananas").is_empty():
				break
		if get_nodes_in_group("enemy_bananas").is_empty():
			_check(false, "Ordinary stage produced a throw")
			return
		for frame in 240:
			if get_nodes_in_group("enemy_bananas").is_empty():
				break
			await physics_frame
		if data.act_parries or not get_nodes_in_group("enemy_bananas").is_empty():
			_check(false, "Ordinary miss resolved before restart")
			return
		var start := Engine.get_physics_frames()
		await _tap(KEY_ESCAPE)
		await _tap(KEY_RIGHT)
		if not _focused("PauseRestartBtn"):
			_check(false, "Ordinary restart reachable")
			return
		await _tap(KEY_ENTER)
		_event(KEY_D, true)
		var rolling := true
		for frame in 500:
			await physics_frame
			if rolling and scene._player.position.x > 865:
				_event(KEY_D, false)
				rolling = false
			if frame == 393:
				_event(KEY_SPACE, true)
			if frame == 429:
				normal.append(Engine.get_physics_frames() - start)
				_event(KEY_SHIFT, true)
			if frame == 431:
				_event(KEY_SHIFT, false)
		_event(KEY_SPACE, false)
		_event(KEY_D, false)
		_check(
			data.act_parries == 1 and data.act_sockets == 1 and data.score >= 350,
			"Ordinary Act 1 restart %d banks a different throw" % (trial + 1)
		)
		if trial < 2:
			await _tap(KEY_ESCAPE)
			await _tap(KEY_RIGHT)
			await _tap(KEY_ENTER)
	normal.sort()
	print("[TIMING] Ordinary ", normal, " median ", normal[1])
	await _tap(KEY_ESCAPE)
	await _tap(KEY_RIGHT)
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	_check(_focused("StageSelectActBtn_0"), "Return from ordinary practice")


func _trigger(value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.device = PAD
	motion.axis = JOY_AXIS_TRIGGER_LEFT
	motion.axis_value = value
	Input.parse_input_event(motion)
	Input.flush_buffered_events()


func _bindings() -> void:
	data.controls.bind(3, KEY_F, false)
	data.controls.bind(3, JOY_BUTTON_X, true)
	if not await _choose("WheelieDrillBtn"):
		return
	drill = main._active_scene
	_check(await _attempt(BANK, false), "Remapped key after ordinary practice")
	await _tap(KEY_ENTER)
	_check(await _attempt(BANK, true), "Remapped pad button")
	await _tap(KEY_ENTER)
	await _until(120)
	_trigger(0.34)
	await _until(BANK)
	_check(not drill.rider.attempted, "LT below threshold stays idle")
	_trigger(0.65)
	await physics_frame
	_trigger(0.0)
	await _until(301)
	_check(drill.socket.is_socket_powered(), "LT above threshold banks once")
	await _tap(KEY_ENTER)
	await _until(301)
	var mark: int = drill.ticks
	for frame in 120:
		await physics_frame
	_check(
		not drill.rider.attempted and drill.result.begins_with("Missed")
		and drill.ticks == mark and _focused("RetryBtn"),
		"No-input miss waits indefinitely for a choice"
	)
	await _tap(JOY_BUTTON_B, PAD)
	_check(_focused("WheelieDrillBtn"), "Pad back returns to the drill row")
	data.controls.bind(3, KEY_SHIFT, false)
	data.controls.bind(3, JOY_BUTTON_LEFT_SHOULDER, true)


func _run() -> void:
	data = root.get_node("GameData")
	seats = root.get_node("SeatInput")
	if data.is_player_save():
		quit(2)
		return
	for ext in ["", ".bak", ".tmp", ".ghost", ".ghost.tmp"]:
		if FileAccess.file_exists(data.save_path + ext):
			quit(2)
			return
	_fixture()
	var before := _profile()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seats.assign_seat_device(0, PAD, true)
	seats.assign_seat_device(1, OTHER, true)
	if not await _choose("StageSelectBtn") or not await _choose("WheelieDrillBtn"):
		quit(1)
		return
	drill = main._active_scene
	_check(_clean_start() and data.practice_mode and not data.coop_mode, "Solo title entry")
	await _controls()
	if not failed:
		await _replays()
	_check(_profile() == before, "Live progress, scores, act counters, Continue and ghost bytes")
	if not failed:
		await _ordinary()
		_check(_profile() == before, "Ordinary practice restores the same profile")
	if not failed:
		await _bindings()
	if not failed:
		await _tap(KEY_ESCAPE)
		await _choose("MuseumStartBtn")
		_check(main._active_scene.get_museum_mode() == 0, "Original still starts on its title")
		await _tap(KEY_ESCAPE)
		_check(_focused("MuseumStartBtn") and _profile() == before, "Original exit isolation")
	if not failed:
		print("[WHEELIE] ALL CHECKS PASSED")
	quit(1 if failed else 0)
