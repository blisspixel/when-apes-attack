extends SceneTree

## Run after import with --path game --script ../scripts/verify_original.gd
## --fixed-fps 60 --headless --audio-driver Dummy -- --seed=20000728 --save-path=/tmp/test.cfg
## Only read game state here. All interaction goes through the regular input pipeline.

enum Mode { TITLE, MENU, PLAY, CREDITS, CONTROLS, PAUSE, GAME_OVER }

const SECRET := [KEY_A, KEY_N, KEY_D, KEY_R, KEY_E, KEY_W]
const ARROWS := [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]

var _main: Node
var _museum: Node
var _data: Node
var _pad_id: int
var _failed := false


func _initialize() -> void:
	# A runtime error inside a coroutine must not strand a headless process.
	process_frame.connect(_watchdog)
	_run.call_deferred()


func _watchdog() -> void:
	if Engine.get_process_frames() > 40000:
		printerr("[ORIGINAL-VERIFY] Timed out")
		quit(2)


func _check(ok: bool, message: String) -> bool:
	print("[ORIGINAL-VERIFY] ", "PASS " if ok else "FAIL ", message)
	_failed = _failed or not ok
	return ok


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = code + 32 if code >= KEY_A and code <= KEY_Z else 0
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	await process_frame
	_key(code, false)
	await process_frame


func _button(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = _pad_id
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame


func _enter_museum() -> bool:
	# Continue adds a focus stop when the isolated save contains a checkpoint.
	for _i in range(10):
		var focus := root.gui_get_focus_owner()
		if focus and focus.name == "MuseumStartBtn":
			await _tap(KEY_ENTER)
			_museum = _main.get("_active_scene")
			return _check(
				is_instance_valid(_museum) and _museum.has_method("get_museum_mode")
				and _museum.get_museum_mode() == Mode.TITLE, "Museum title"
			)
		await _tap(KEY_DOWN)
	return _check(false, "Museum button reachable from the title")


func _menu() -> void:
	await _button(JOY_BUTTON_A)
	_check(_museum.get_museum_mode() == Mode.MENU, "P1 pad skips the title")
	await _button(JOY_BUTTON_DPAD_LEFT)
	await _button(JOY_BUTTON_A)
	_check(_museum.get_museum_mode() == Mode.CONTROLS, "Controls")
	await _tap(KEY_ENTER)
	await _tap(KEY_LEFT)
	await _tap(KEY_ENTER)
	_check(_museum.get_museum_mode() == Mode.CREDITS, "Credits")
	await _tap(KEY_SPACE)
	await _tap(KEY_RIGHT)
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	_check(_museum.get_museum_mode() == Mode.PLAY, "Start")


func _tick(target: int) -> void:
	# The original runs at 20 Hz. Observe completed ticks, independent of input phase.
	for _i in range(60):
		if _museum.get_steps_executed() >= target:
			break
		await process_frame
	if _museum.get_steps_executed() != target:
		_check(false, "Expected tick %d, got %d" % [target, _museum.get_steps_executed()])


func _movement() -> void:
	_key(KEY_D, true)
	await _tick(5)
	_key(KEY_D, false)
	_check(_museum._frodo_box.position == Vector2(370, 320), "Five ticks of movement")
	await _button(JOY_BUTTON_START)
	var stopped_at: int = _museum.get_steps_executed()
	for _i in range(30):
		await process_frame
	_check(
		_museum.get_museum_mode() == Mode.PAUSE and _museum.get_steps_executed() == stopped_at,
		"Pad pause freezes simulation"
	)
	await _tap(KEY_P)
	_check(_museum.get_museum_mode() == Mode.PLAY, "Keyboard resume")

	# The first jump rises for six ticks. The second rises for only five.
	var start: int = _museum.get_steps_executed()
	_key(KEY_SPACE, true)
	await _tick(start + 6)
	_key(KEY_SPACE, false)
	_check(_museum._frodo_box.position.y == 200, "First jump apex")
	await _tick(start + 12)
	_key(KEY_SPACE, true)
	await _tick(start + 17)
	_key(KEY_SPACE, false)
	_check(_museum._frodo_box.position.y == 220, "Second jump apex")
	await _tick(24)
	var active := func(ape: Dictionary) -> bool: return ape.active
	_check(not _museum._monkeys.any(active), "No spawn before tick 25")
	await _tick(25)
	_check(_museum._monkeys.filter(active).size() == 1, "First spawn on tick 25")


func _camp_audio(expected: String) -> bool:
	var audio = root.get_node("AudioEngine")
	if audio._current_track != "none":
		return false
	var heard := false
	for player in audio._sfx_pool:
		if player.stream == null:
			continue
		if player.pitch_scale != 1.0:
			return false
		var key = audio._wavs.find_key(player.stream)
		if key not in ["pistolshot", "herohit", "monkeydie"]:
			return false
		if key == expected:
			heard = true
	return heard


func _play_to_replay() -> void:
	for code in ARROWS:
		_key(code, true)
	await _tick(26)
	_check(
		_museum._bullets.size() == 3 and _museum._bullet_count == 1,
		"Four simultaneous arrows wrap the three slots"
	)
	_check(_camp_audio("pistolshot"), "Camp shot at original pitch without music")
	_key(KEY_UP, false)
	_key(KEY_DOWN, false)
	for _i in range(5400):
		if _museum._level > 1 or _museum.get_museum_mode() != Mode.PLAY:
			break
		await process_frame
	_key(KEY_LEFT, false)
	_key(KEY_RIGHT, false)
	_check(_museum._level == 2 and _museum._kills == 10, "Level 2 after ten kills")
	_check(_camp_audio("monkeydie"), "Camp defeat recording")
	for _i in range(30000):
		if _museum.get_museum_mode() != Mode.PLAY:
			break
		await process_frame
	_check(_museum.get_museum_mode() == Mode.GAME_OVER and _museum._lives == 0, "Game over")
	_check(_camp_audio("herohit"), "Camp impact and no healing cue")
	for _i in range(125):
		if _museum.get_museum_mode() == Mode.MENU:
			break
		await process_frame
	_check(_museum.get_museum_mode() == Mode.MENU, "Automatic return to camp menu")
	await _tap(KEY_ENTER)
	_check(
		_museum.get_museum_mode() == Mode.PLAY and _museum._level == 1
		and _museum._kills == 0 and _museum._health == 100 and _museum._lives == 3,
		"Replay resets the run"
	)


# A controlled collision after the full input run, isolated from its random sequence.
func _overlaps() -> void:
	_museum._init_2000_state()
	_museum._kills = 9
	for i in 2:
		var x := 100 + i * 300
		var m: Dictionary = _museum._monkeys[i]
		m.active = true
		m.box = Rect2(x, 200, 81, 91)
		m.loc = Vector2(x, 200)
		m.goal = m.loc
		m.new_move = false
		_museum._spawn_2000_bullet(4, x - 20, 230)
	_museum._step_2000_frame()
	_check(_museum._kills == 11, "Two bullets hit distinct targets on the same tick")
	_check(_museum._level == 2 and _museum._kills_rem in range(40, 61),
		"Crossing ten in one tick still advances one wave")
	_museum._step_2000_frame()
	_check(_museum._level == 2 and _museum._monkeys[0].speed == 20,
		"Wave speed increases once")
	_museum._init_2000_state()
	for i in 2:
		var m: Dictionary = _museum._monkeys[i]
		m.active = true
		m.box = Rect2(290, 280, 81, 91)
		m.loc = m.box.position
		m.goal = m.loc
		m.new_move = false
	_museum._step_2000_frame()
	_check(_museum._health == 90 and _museum._hit_delay == 1, "Two contacts cost one hit")
	_museum._step_2000_frame()
	_check(_museum._health == 90 and _museum._hit_delay == 2, "Contact delay survives overlap")
	_museum._init_2000_state()
	_museum._lives = 1
	_museum._health = 10
	_museum._kills = 9
	_museum._level = 1
	_museum._kills_rem = 10
	_museum._dead_monkeys[0]["active"] = true
	_museum._dead_monkeys[0]["count"] = 2
	var fatal_ape: Dictionary = _museum._monkeys[0]
	fatal_ape.active = true
	fatal_ape.box = Rect2(290, 280, 81, 91)
	fatal_ape.loc = fatal_ape.box.position
	fatal_ape.goal = fatal_ape.loc
	fatal_ape.new_move = false
	_museum._step_2000_frame()
	_check(
		_museum._mode == Mode.GAME_OVER
		and _museum._lives == 0
		and int(_museum._dead_monkeys[0]["count"]) == 2
		and _museum._level == 1,
		"Fatal Game Over tick exits before dead-monkey animation and level-up"
	)
	_museum._init_2000_state()


func _check_secret(before: Dictionary) -> void:
	for code in SECRET:
		await _tap(code)
	_check(not _data.andrew_mode and not _main._andrew_overlay.visible, "Museum ignores secret")
	for code in SECRET.slice(0, 3):
		await _tap(code)
	await _button(JOY_BUTTON_BACK)
	_check(_main._active_scene == null, "Pad Back exits to the modern title")
	for code in SECRET.slice(3):
		await _tap(code)
	_check(not _data.andrew_mode, "Partial secret cannot cross the museum boundary")
	_check(_data.snapshot_modern_campaign_progress() == before, "Modern campaign unchanged")
	for code in SECRET:
		await _tap(code)
	_check(
		_data.andrew_mode and _data.bananas == before.bananas + 15
		and _main._andrew_badge.visible and _main._andrew_overlay.visible,
		"Complete modern secret still works"
	)
	if not await _enter_museum():
		return
	_check(not _main._andrew_badge.visible and not _main._andrew_overlay.visible,
		"Modern overlays hidden during museum visit")
	await _tap(KEY_ESCAPE)
	_check(_main._active_scene == null and _main._andrew_badge.visible, "Modern badge restored")


func _run() -> void:
	_data = root.get_node("GameData")
	var path: String = ProjectSettings.globalize_path(_data.save_path).simplify_path()
	if (
		_data.is_player_save()
		or not _data.deterministic_seed_enabled or _data.deterministic_seed != 20000728
	):
		printerr("[ORIGINAL-VERIFY] Supply --seed=20000728 and an isolated --save-path")
		quit(2)
		return
	var exists := FileAccess.file_exists(path)
	var digest := FileAccess.get_sha256(path) if exists else ""
	var before: Dictionary = _data.snapshot_modern_campaign_progress()
	var persisted: Dictionary = _data.snapshot_persisted_campaign_state()
	var seats := root.get_node("SeatInput")
	if seats.get_seat_device(0) < 0:
		Input.joy_connection_changed.emit(7, true)
	_pad_id = seats.get_seat_device(0)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	await process_frame
	for code in SECRET.slice(0, 3):
		await _tap(code)
	if not await _enter_museum():
		quit(1)
		return
	await _menu()
	if not _failed:
		await _movement()
	if not _failed:
		await _play_to_replay()
	if not _failed:
		_overlaps()
		await _check_secret(before)
	_check(_data.snapshot_persisted_campaign_state() == persisted, "Persisted progress unchanged")
	if exists:
		_check(
			digest != "" and FileAccess.file_exists(path) and FileAccess.get_sha256(path) == digest,
			"Save unchanged"
		)
	else:
		_check(not FileAccess.file_exists(path), "No new save written")
	if not _failed:
		print("[ORIGINAL-VERIFY] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
