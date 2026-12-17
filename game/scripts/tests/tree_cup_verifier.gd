extends Node

## A complete solo run through normal controls, followed by a 2P rally and
## deterministic landings to isolate scoring and the one-use garden rule.

const Cup = preload("res://scripts/modes/tree_cup.gd")
const PAD_ONE := 4
const PAD_TWO := 7

var _checks: Array[Dictionary] = []
var _passed := 0
var _room: Cup


func run(main: Node) -> void:
	GameData.score = 590
	GameData.owned_upgrades["twin_jet"] = true
	var before := GameData.snapshot_persisted_campaign_state()
	var progress := GameData.snapshot_modern_campaign_progress()
	SeatInput.assign_seat_device(0, PAD_ONE, true)
	SeatInput.assign_seat_device(1, PAD_TWO, true)
	await _steps(5)
	var cover: TextureRect = main.get("_menu_root").find_child("TitlePoster", true, false)
	_check("modern artwork", cover.texture == preload("res://assets/arcade/cover.png"))
	if await _launch(main, "TreeCupSoloBtn"):
		await _solo()
		await _return_to_menu(main)
		_check("solo selection restored", get_viewport().gui_get_focus_owner().name == "TreeCupSoloBtn")
	if await _launch(main, "TreeCupVersusBtn"):
		await _versus()
		await _return_to_menu(main)
	_check("campaign preserved", GameData.snapshot_persisted_campaign_state() == before
		and GameData.snapshot_modern_campaign_progress() == progress)
	_finish()


func _launch(main: Node, button: String) -> bool:
	var targets := [button] if main.get("_sub_panel").visible else ["ModeSelectBtn", button]
	for target in targets:
		if target == "TreeCupVersusBtn":
			_tap(PAD_ONE, JOY_BUTTON_DPAD_RIGHT)
			await _steps(2)
		for i in 8:
			var focus := get_viewport().gui_get_focus_owner()
			if focus and focus.name == target:
				break
			_tap(PAD_ONE, JOY_BUTTON_DPAD_DOWN)
			await _steps(2)
		var current := get_viewport().gui_get_focus_owner()
		var found: bool = current != null and current.name == target
		_check("navigate to " + target, found)
		if not found:
			return false
		_tap(PAD_ONE, JOY_BUTTON_A)
		await _steps(4)
	_room = main.get("_active_scene") as Cup
	_check("launch " + button, _room != null and _room.state == Cup.State.READY)
	return _room != null


func _solo() -> void:
	_check("one chair, no upgrades", _room.riders.size() == 1 and GameData.owned_upgrades.is_empty())
	_tap(PAD_TWO, JOY_BUTTON_START)
	_axis(PAD_TWO, JOY_AXIS_LEFT_X, 1)
	await _steps(8)
	_axis(PAD_TWO, JOY_AXIS_LEFT_X, 0)
	_check("unoccupied seat ignored", _room.state == Cup.State.READY)
	Input.action_press("shoot_right")
	await _steps(4)
	Input.action_release("shoot_right")
	_check("predictable first serve", absf(_room.landing_x() - 220) < 1)
	var shots: Array[String] = []
	var driver := _room.riders[0]
	for i in 780:
		await _steps(1)
		var live := _room.state == Cup.State.LIVE
		if live and _room.scores[0] == 1 and not _room.last_shot and _room.ball.y > 297:
			Input.action_press("dash")
		else:
			Input.action_release("dash")
		if _room.scores[0] == 2:
			if driver.position.x > 173:
				Input.action_press("move_left")
			else:
				Input.action_release("move_left")
			if live and _room.ball.y > 175:
				Input.action_press("jump")
		if _room.last_shot and _room.last_shot not in shots:
			shots.append(_room.last_shot)
		if _room.state == Cup.State.FINISHED:
			break
	for action in ["move_left", "jump", "dash"]:
		Input.action_release(action)
	_check("three distinct returns", shots == ["LOB", "DRIVE", "HOVER"])
	_check("stripes cleared without moving the seed", _room.scores == [3, 0])
	_check("one garden per point", _room.gardens.size() == 3)
	_check("first to three", _room.state == Cup.State.FINISHED)
	if _room.state != Cup.State.FINISHED:
		return
	_tap(PAD_ONE, JOY_BUTTON_A)
	await _steps(4)
	_check("rematch resets garden", _room.state == Cup.State.READY and _room.gardens.is_empty())
	await _drop(885)
	_check("missed stripe is a let", _room.scores == [0, 0] and _room.gardens.is_empty())
	for x in [70, 340, 425]:
		await _drop(x)
	_check("three misses lose", _room.state == Cup.State.FINISHED and _room.scores == [0, 3])


func _drop(x: float) -> void:
	_room.state = Cup.State.LIVE
	_room.ball = Vector2(x, 420)
	_room.velocity = Vector2(0, 220)
	await _steps(2)


func _versus() -> void:
	_check("two independent chairs", _room.riders.size() == 2 and GameData.coop_mode)
	_axis(PAD_TWO, JOY_AXIS_TRIGGER_RIGHT, 1)
	await _steps(4)
	_axis(PAD_TWO, JOY_AXIS_TRIGGER_RIGHT, 0)
	_check("P2 serves", _room.state == Cup.State.LIVE)
	_tap(PAD_TWO, JOY_BUTTON_START)
	var at := _room.ball
	await _steps(8)
	_check("P2 timeout", _room.state == Cup.State.PAUSED and _room.ball == at)
	_tap(PAD_ONE, JOY_BUTTON_A)
	await _steps(4)
	_check("P1 resumes", _room.state == Cup.State.LIVE and _room.ball != at)
	Input.joy_connection_changed.emit(PAD_TWO, false)
	_check("disconnect stops rally", _room.state == Cup.State.PAUSED and SeatInput.reassign_mode)
	_tap(PAD_ONE, JOY_BUTTON_A)
	_check("partner cannot steal seat", SeatInput.reassign_mode)
	_tap(11, JOY_BUTTON_A)
	_check("rejoin restores rally", _room.state == Cup.State.LIVE
		and SeatInput.get_seat_device(1) == 11)
	for i in 220:
		if _room.rally >= 2 or _room.state != Cup.State.LIVE:
			break
		await _steps(1)
	_check("two-sided rally", _room.longest >= 2)
	_axis(11, JOY_AXIS_LEFT_X, -1)
	var start := _room.riders[1].position.x
	await _steps(8)
	_axis(11, JOY_AXIS_LEFT_X, 0)
	_check("replacement steers", _room.riders[1].position.x < start)
	await _drop(890)
	_check("first point plants", _room.scores == [1, 0] and _room.gardens.size() == 1)
	await _drop(890)
	_check("spring saves point", _room.last_shot == "SPRING" and _room.velocity.x < 0
		and _room.velocity.y < 0 and _room.gardens.is_empty() and _room.scores == [1, 0])
	await _drop(890)
	_check("spring works once", _room.scores == [2, 0])
	await _drop(64)
	_check("other chair scores", _room.scores == [2, 1])
	await _drop(540)
	_check("versus result", _room.scores == [3, 1] and _room.state == Cup.State.FINISHED)


func _return_to_menu(main: Node) -> void:
	if _room.state not in [Cup.State.FINISHED, Cup.State.PAUSED]:
		_tap(PAD_ONE, JOY_BUTTON_START)
	_tap(PAD_ONE, JOY_BUTTON_DPAD_LEFT)
	_tap(PAD_ONE, JOY_BUTTON_A)
	await _steps(4)
	_check("return to Arcade", main.get("_active_scene") == null and not SeatInput.gameplay_active
		and main.get("_sub_panel").visible
		and get_viewport().gui_get_focus_owner().name.begins_with("TreeCup"))
	if main.get("_active_scene") != null:
		main.call("_show_menu")
		await _steps(3)


func _steps(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _axis(device: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(device: int, button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = device
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _check(label: String, ok: bool) -> void:
	_checks.append({"name": label, "passed": ok})
	_passed += int(ok)
	print("[CUP-VERIFY] ", "PASS " if ok else "FAIL ", label)


func _finish() -> void:
	var ok := _passed == _checks.size()
	var report := {
		"suite": "tree_cup_verifier",
		"passed": ok,
		"checks_passed": _passed,
		"checks_total": _checks.size(),
		"checks": _checks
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
	print("[CUP-VERIFY] ", result, " ", _passed, "/", _checks.size())
	get_tree().quit(0 if ok else 1)
