extends Node

## Play the relay through keyboard actions and routed joypad events.

const Relay = preload("res://scripts/modes/special_delivery.gd")
const PAD_ONE := 4
const PAD_TWO := 7
const REPLACEMENT := 11

var _checks: Array[Dictionary] = []
var _passed := 0
var _room: Relay


func run(main: Node) -> void:
	_check_audio()
	GameData.score = 9841
	GameData.owned_upgrades["twin_jet"] = true
	GameData.grant_weapon("shotgun", 21)
	GameData.select_weapon("shotgun")
	var path := GameData.save_path
	var digest := FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
	var before := GameData.snapshot_persisted_campaign_state()
	var progress := GameData.snapshot_modern_campaign_progress()
	SeatInput.assign_seat_device(0, PAD_ONE, true)
	SeatInput.assign_seat_device(1, PAD_TWO, true)
	await _launch_with_pad(main)
	if _room:
		await _conveyor_route()
		await _lower_route()
		_tap(PAD_ONE, JOY_BUTTON_START)
		_tap(PAD_ONE, JOY_BUTTON_DPAD_LEFT)
		_tap(PAD_ONE, JOY_BUTTON_A)
		await _steps(4)
		_check("return to menu", main.get("_active_scene") == null and not SeatInput.gameplay_active)
		if main.get("_active_scene") != null:
			main.call("_show_menu")
			await _steps(3)
		await _coop_route(main)
		main.call("_show_menu")
		await _steps(3)
		await _comparison(main)
		var after := FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
		_check("no campaign bytes changed or created", digest == after)
		_check("campaign untouched", GameData.snapshot_persisted_campaign_state() == before
			and GameData.snapshot_modern_campaign_progress() == progress)
	_finish()


func _check_audio() -> void:
	var old := AudioEngine._deluxe_sfx
	var style := GameData.audio_pack
	var volume := GameData.sfx_volume
	GameData.audio_pack = "deluxe"
	GameData.sfx_volume = 1.0
	AudioEngine._deluxe_sfx = {}
	var waveforms := {}
	for key in ["punch", "banana_parry", "unlock", "near_miss", "stamp"]:
		AudioEngine.play_synth(key)
		var stream := AudioEngine._sfx_pool[AudioEngine._sfx_idx - 1].stream
		if stream is AudioStreamWAV and stream.get_length() > 0:
			waveforms[hash(stream.data)] = true
	_check("five distinct fallback cues", waveforms.size() == 5)
	AudioEngine._deluxe_sfx = {"unlock": AudioEngine._synth_cache.stamp}
	AudioEngine.play_synth("unlock")
	var custom := AudioEngine._sfx_pool[AudioEngine._sfx_idx - 1].stream
	AudioEngine.play_synth("banana_parry")
	var fallback := AudioEngine._sfx_pool[AudioEngine._sfx_idx - 1].stream
	_check("partial pack", custom == AudioEngine._synth_cache.stamp
		and fallback == AudioEngine._synth_cache.banana_parry)
	GameData.audio_pack = "classic_2000"
	AudioEngine.play_synth("unlock")
	var classic := AudioEngine._sfx_pool[AudioEngine._sfx_idx - 1].stream
	_check("sound style bypasses pack", classic == AudioEngine._synth_cache.unlock)
	GameData.audio_pack = style
	GameData.sfx_volume = volume
	AudioEngine._deluxe_sfx = old


func _comparison(main: Node) -> void:
	for trial in [Relay.Trial.SWITCH, Relay.Trial.OPEN]:
		main.call("_start_special_delivery", false, trial)
		_room = main.get("_active_scene")
		await _steps(45)
		_check("trial start %d" % trial, _room.elapsed == 0 and _room.trial == trial)
		if trial == Relay.Trial.OPEN:
			for leg in 3:
				var direction := "move_left" if leg == 1 else "move_right"
				Input.action_press(direction)
				for tick in 210:
					if _room.delivered > leg:
						break
					await _steps(1)
				Input.action_release(direction)
				_check("open crossing %d" % leg, _room.powered and _room.delivered == leg + 1)
			_check("no score in trial", _room.best_score == 0 and _room.charges == 0)
		else:
			_check("switch starts closed", _room.shutter_closed() and not _room.powered)
		main.call("_show_menu")
		await _steps(3)


func _launch_with_pad(main: Node) -> void:
	await _steps(5)
	for i in 3:
		if get_viewport().gui_get_focus_owner() == main.get("_modes_btn"):
			break
		_tap(PAD_ONE, JOY_BUTTON_DPAD_DOWN)
		await _steps(2)
	_check("offline lookout bundled", FileAccess.file_exists("res://lookout.html"))
	_check("arcade menu reachable", get_viewport().gui_get_focus_owner() == main.get("_modes_btn"))
	_tap(PAD_ONE, JOY_BUTTON_A)
	await _steps(4)
	var focused := get_viewport().gui_get_focus_owner()
	_check("solo focused", focused != null and focused.name == "DeliverySoloBtn")
	_tap(PAD_ONE, JOY_BUTTON_A)
	await _steps(2)
	_room = main.get("_active_scene")
	_check("pad launches relay", _room != null)


func _conveyor_route() -> void:
	await _steps(32)
	_check("solo ready", _room.riders.size() == 1 and _room.riders[0].is_on_floor())
	_check("fixed loadout", GameData.active_weapon == "pistol" and GameData.owned_upgrades.is_empty())
	var first := _room.battery.get_instance_id()
	_axis(PAD_TWO, JOY_AXIS_LEFT_X, 1)
	_tap(PAD_TWO, JOY_BUTTON_START)
	await _steps(112)
	_check("unoccupied seat ignored", _room.state == Relay.State.RUNNING and _room.elapsed == 0)
	_check("missed toss replaced", _room.battery.get_instance_id() != first)
	for leg in Relay.LOADS:
		var side := "left" if leg == 1 else "right"
		Input.action_press("shoot_" + side)
		for i in 180:
			if _room.powered:
				break
			await _steps(1)
		Input.action_release("shoot_" + side)
		_check("charge %d" % (leg + 1), _room.powered and _room.charges == leg + 1)
		Input.action_press("move_" + side)
		for i in 210:
			if _room.delivered > leg:
				break
			await _steps(1)
		Input.action_release("move_" + side)
		_check("dispatch %d" % (leg + 1), _room.delivered == leg + 1 and _room.spills == 0)
		if _room.delivered <= leg:
			print("Rider position ", _room.riders[0].position, " parcel ", _room.parcel)
			break
	_check("score recorded", _room.state == Relay.State.DELIVERED and _room.best_score >= 3750)
	_tap(PAD_ONE, JOY_BUTTON_A)
	await _steps(6)
	_check("retry resets relay", _room.delivered == 0 and _room.elapsed == 0 and _room.best_score > 0)
	_check("retry clears credits", _room.credits.is_empty() and _room.powered_by == -1)


func _coop_route(main: Node) -> void:
	main.call("_start_special_delivery", true)
	_room = main.get("_active_scene")
	await _steps(8)
	_check("two riders", _room.riders.size() == 2 and GameData.coop_mode)
	_axis(PAD_TWO, JOY_AXIS_LEFT_X, 1)
	await _steps(17)
	_axis(PAD_TWO, JOY_AXIS_LEFT_X, 0)
	_check("second seat pickup", _room.carrier == _room.riders[1])
	_tap(PAD_TWO, JOY_BUTTON_START)
	var then := _room.elapsed
	var here := _room.riders[1].position
	await _steps(12)
	_check("second seat pause", _room.elapsed == then and _room.riders[1].position == here)
	_tap(PAD_ONE, JOY_BUTTON_START)
	_check("first seat resume", _room.state == Relay.State.RUNNING)
	_axis(PAD_TWO, JOY_AXIS_LEFT_X, 1)
	await _steps(65)
	_check("spill saves parcel", _room.spills == 1 and _room.carrier == _room.riders[1])
	_check("no premature delivery", _room.credits.is_empty())
	_axis(PAD_TWO, JOY_AXIS_LEFT_X, 0)
	Input.joy_connection_changed.emit(PAD_TWO, false)
	_check("disconnect freezes relay", SeatInput.reassign_mode and _room.state == Relay.State.PAUSED)
	_tap(PAD_ONE, JOY_BUTTON_A)
	_check("partner cannot steal seat", SeatInput.reassign_mode)
	_tap(REPLACEMENT, JOY_BUTTON_A)
	var back := SeatInput.get_seat_device(1) == REPLACEMENT
	var restored := back and _room.state == Relay.State.RUNNING
	_check("new pad resumes relay", restored)
	await _team_leg(1, REPLACEMENT, REPLACEMENT, PAD_ONE)
	_check("P2 dispatch after reconnect", _room.credits == [{"power": 1, "delivery": 1}])
	await _team_leg(2, PAD_ONE, PAD_ONE, REPLACEMENT)
	_tap(PAD_ONE, JOY_BUTTON_START)
	_check("P1 return trip", _room.state == Relay.State.PAUSED
		and _room.credits.size() == 2 and _room.credits[1] == {"power": 0, "delivery": 0})
	_tap(PAD_ONE, JOY_BUTTON_START)
	await _team_leg(3, REPLACEMENT, PAD_ONE, REPLACEMENT)
	_check("final team credits", _room.state == Relay.State.DELIVERED and _room.credits == [
		{"power": 1, "delivery": 1},
		{"power": 0, "delivery": 0},
		{"power": 1, "delivery": 0},
	])


func _team_leg(leg: int, shooter: int, driver: int, partner: int) -> void:
	var direction := -1.0 if leg == 2 else 1.0
	_axis(shooter, JOY_AXIS_RIGHT_X, direction)
	for i in 165:
		if _room.powered:
			break
		await _steps(1)
	_axis(shooter, JOY_AXIS_RIGHT_X, 0)
	_check("power for parcel %d" % leg, _room.powered_by == SeatInput.get_device_seat(shooter)
		and _room.charges == leg and _room.credits.size() == leg - 1)
	_axis(driver, JOY_AXIS_LEFT_X, direction)
	# P2 already carries the first parcel. Start the later trips with a head start.
	if leg > 1:
		await _steps(14)
	_axis(partner, JOY_AXIS_LEFT_X, direction)
	for i in 180:
		if _room.delivered == leg:
			break
		await _steps(1)
	_axis(driver, JOY_AXIS_LEFT_X, 0)
	await _steps(24)
	_axis(partner, JOY_AXIS_LEFT_X, 0)


func _lower_route() -> void:
	var rider := _room.riders[0]
	# Let a toss sail past the rider, then hit it away from the socket.
	for i in 130:
		if is_instance_valid(_room.battery) and _room.battery.position.x <= 58:
			break
		await _steps(1)
	Input.action_press("shoot_left")
	await _steps(4)
	Input.action_release("shoot_left")
	_check("wrong-way return", is_instance_valid(_room.battery) and _room.battery.parried
		and _room.battery.velocity.x < 0 and not _room.powered)
	Input.action_press("move_right")
	for i in 120:
		if rider.position.y > 350:
			break
		await _steps(1)
	Input.action_press("dash")
	await _steps(2)
	Input.action_release("dash")
	_check("wheelie under shutter", rider.is_dashing and _room.carrier == rider)
	for i in 90:
		if rider.is_on_floor() and rider.position.x >= 665:
			break
		await _steps(1)
	_check("cross spill", _room.spills == 0 and rider.position.x >= 665)
	Input.action_press("jump")
	for i in 120:
		if _room.delivered == 1:
			break
		await _steps(1)
	Input.action_release("jump")
	Input.action_release("move_right")
	_check("hover to dock with no power", _room.delivered == 1 and _room.charges == 0)
	_check("bypass gets no power credit", _room.credits == [{"power": -1, "delivery": 0}])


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
	print("[DELIVERY-VERIFY] ", "PASS " if ok else "FAIL ", label)


func _finish() -> void:
	var ok := _passed == _checks.size()
	var report := {
		"suite": "special_delivery_verifier",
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
	print("[DELIVERY-VERIFY] ", result, " ", _passed, "/", _checks.size())
	get_tree().quit(0 if ok else 1)
