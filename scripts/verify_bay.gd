extends SceneTree

## Exercise the Loading Bay toy test and Handoff Line trials (Issue #10).

var main: Node
var failed := false
var held := {}


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		printerr("[BAY-VERIFY] Timed out")
		quit(2)
	)
	call_deferred("_run")


func _check(ok: bool, copy: String) -> void:
	failed = failed or not ok
	print("[BAY-VERIFY] ", "PASS " if ok else "FAIL ", copy)


func _key(code: Key, down: bool) -> void:
	if held.get(code, false) == down:
		return
	held[code] = down
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _release_all() -> void:
	for code in held.keys():
		_key(code, false)


func _tap(code: Key) -> void:
	_key(code, true)
	await physics_frame
	_key(code, false)
	for _i in 3:
		await physics_frame


func _focus_option(target_name: String, max_steps := 14) -> bool:
	for _i in max_steps:
		var f := root.gui_get_focus_owner()
		if f and f.name == target_name:
			return true
		await _tap(KEY_DOWN)
	var final_f := root.gui_get_focus_owner()
	return final_f != null and final_f.name == target_name


func _open_bay_option(btn_name: String) -> Node:
	main._modes_btn.grab_focus()
	main._open_arcade("TrialsBtn")
	await _tap(KEY_ENTER)
	if not await _focus_option("BayBtn", 12):
		return null
	await _tap(KEY_ENTER)
	if not await _focus_option(btn_name, 6):
		return null
	await _tap(KEY_ENTER)
	for _i in 4:
		await process_frame
	return main._active_scene


func _run_toy_sandbox() -> void:
	var room := await _open_bay_option("BayToyPair")
	if not room:
		_check(false, "Launch Loading Bay co-op from Field trials")
		return
	_check(
		room.trial == room.Trial.TOY and room.riders.size() == 2 and room._shelf != null,
		"Loading Bay launches with two riders and pass shelf"
	)
	_check(room.powered and not room.shutter_closed(), "Loading Bay starts open with no shutter")
	for _i in 40:
		await physics_frame
	_check(room.elapsed == 0.0 and room.spills == 0, "Loading Bay runs without clock pressure")

	# Move P1 to pick up parcel, position P2 across the room, and test parcel passing!
	_key(KEY_D, true)
	for _i in 90:
		if room.carrier == room.riders[0]:
			break
		await physics_frame
	_key(KEY_D, false)
	_check(room.carrier == room.riders[0], "P1 picks up parcel in Loading Bay")

	# Move P2 onto the lower floor around x=620 while P1 moves to x=255 facing right
	_key(KEY_L, true)
	_key(KEY_D, true)
	for _i in 180:
		var p1_ok: bool = room.riders[0].position.x >= 255.0
		var p2_ok: bool = room.riders[1].position.x >= 600.0 and room.riders[1].is_on_floor()
		if p1_ok:
			_key(KEY_D, false)
		if p2_ok:
			_key(KEY_L, false)
		if p1_ok and p2_ok:
			break
		await physics_frame
	_release_all()

	# P1 tosses parcel with Brake (S); P2 moves toward landing parcel to catch pass
	await _tap(KEY_S)
	_check(room.carrier == null and room.last_thrower == 0, "Brake launches parcel from P1")
	for _i in 160:
		if room.carrier == room.riders[1]:
			break
		if room.carrier == null:
			_key(KEY_J, room.parcel.x < room.riders[1].position.x - 10.0)
			_key(KEY_L, room.parcel.x > room.riders[1].position.x + 10.0)
		await physics_frame
	_release_all()
	_check(
		room.carrier == room.riders[1] and room.passes == 1,
		"P2 catches parcel for partner pass"
	)

	# Move P2 back to EAST dock (hover up from floor onto east deck and roll to 872)
	_key(KEY_L, true)
	_key(KEY_I, true)
	for _i in 260:
		if room.landings >= 1:
			break
		if room.riders[1].position.y < room.DECK - 45.0 and room.riders[1].position.x >= 690.0:
			_key(KEY_I, false)
		await physics_frame
	_release_all()
	_check(
		room.landings == 1
		and room.state == room.State.RUNNING
		and room.dispatch == room.WEST
		and room.elapsed == 0.0,
		"Landing flips dock without ending sandbox or starting timer"
	)

	# Pause and return cleanly to Field trials
	await _tap(KEY_ESCAPE)
	_check(room.state == room.State.PAUSED, "Pause opens in Loading Bay")
	await _tap(KEY_LEFT)
	await _tap(KEY_ENTER)
	_check(main._active_scene == null, "Return to menu from Loading Bay")


func _run_handoff_line() -> void:
	var room := await _open_bay_option("BayHandoffPair")
	if not room:
		_check(false, "Launch Handoff Line co-op from Field trials")
		return
	_check(
		room.trial == room.Trial.HANDOFF and room.riders.size() == 2 and room._shelf != null,
		"Handoff Line launches with two riders and pass shelf"
	)

	# Verify the upper belt cycles active -> warning -> gap over 2.6 seconds
	var saw_active := false
	var saw_warning := false
	var saw_gap := false
	for _i in 175:
		if room._belt_active():
			saw_active = true
		else:
			saw_gap = true
		if room._belt_warning():
			saw_warning = true
		await physics_frame
	_check(
		saw_active and saw_warning and saw_gap,
		"Handoff upper belt cycles through active, warning, and gap"
	)

	# Complete all 3 deliveries using lower route + partner handoff on leg 1
	for leg in range(3):
		if leg == 0:
			# P1 picks up parcel first, moves to x>=255; P2 drops onto FLOOR_Y at x>=590
			_key(KEY_D, true)
			for _i in 90:
				if room.carrier == room.riders[0]:
					break
				await physics_frame
			_key(KEY_D, false)
			_key(KEY_D, true)
			_key(KEY_L, true)
			for _i in 320:
				if room.riders[0].position.x >= 255.0:
					_key(KEY_D, false)
				if room.riders[1].position.y < room.FLOOR_Y - 60.0:
					_key(KEY_L, room.riders[1].position.x < 575.0)
				else:
					_key(KEY_L, room.riders[1].position.x < 600.0)
				if (
					room.carrier == room.riders[0]
					and room.riders[0].position.x >= 255.0
					and room.riders[1].position.y >= room.FLOOR_Y - 60.0
					and room.riders[1].position.x >= 590.0
					and not room._belt_active()
				):
					break
				await physics_frame
			_release_all()
			await _tap(KEY_S)
			for _i in 180:
				if room.carrier == room.riders[1]:
					break
				if room.carrier == null:
					_key(KEY_J, room.parcel.x < room.riders[1].position.x - 10.0)
					_key(KEY_L, room.parcel.x > room.riders[1].position.x + 10.0)
				await physics_frame
			_release_all()
			_check(room.carrier == room.riders[1] and room.passes >= 1, "P2 catches handoff pass on lower route")
			_key(KEY_L, true)
			_key(KEY_I, true)
			for _i in 260:
				if room.delivered > leg:
					break
				if room.riders[1].position.y < room.DECK - 45.0 and room.riders[1].position.x >= 690.0:
					_key(KEY_I, false)
				await physics_frame
			_release_all()
		else:
			# Rider nearest parcel carries via safe lower floor or deck to lit dock
			for _i in 480:
				if room.delivered > leg:
					break
				var active_rider: Node2D = room.carrier if room.carrier else room.riders[0]
				if not room.carrier and room.riders[1].position.distance_to(room.parcel) < room.riders[0].position.distance_to(room.parcel):
					active_rider = room.riders[1]
				var target_x: float = room.dispatch.x if room.carrier else room.parcel.x
				var need_climb: bool = room.carrier != null and active_rider.position.y > float(room.DECK) - 45.0 and absf(active_rider.position.x - float(room.dispatch.x)) < 230.0
				var left_k := KEY_A if active_rider.player_id == 0 else KEY_J
				var right_k := KEY_D if active_rider.player_id == 0 else KEY_L
				var jump_k := KEY_SPACE if active_rider.player_id == 0 else KEY_I
				_key(left_k, target_x < active_rider.position.x - 8.0)
				_key(right_k, target_x > active_rider.position.x + 8.0)
				_key(jump_k, need_climb)
				await physics_frame
			_release_all()
		_check(room.delivered == leg + 1, "Handoff leg %d delivered" % (leg + 1))

	_check(
		room.state == room.State.DELIVERED and room.passes >= 1 and room.best_score == 0 and room.spills == 0,
		"Handoff Line completes point-free with zero spills and recorded pass"
	)
	await _tap(KEY_LEFT)
	await _tap(KEY_ENTER)
	_check(main._active_scene == null, "Return from Handoff Line")


func _run() -> void:
	var data := root.get_node("GameData")
	if data.is_player_save() or FileAccess.file_exists(data.save_path):
		quit(2)
		return
	var before: Dictionary = data.snapshot_modern_campaign_progress()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	await _run_toy_sandbox()
	if not failed:
		await _run_handoff_line()

	_check(
		before == data.snapshot_modern_campaign_progress()
		and not FileAccess.file_exists(data.save_path),
		"Loading Bay and Handoff Line never mutate campaign or save"
	)
	if not failed:
		print("[BAY-VERIFY] ALL CHECKS PASSED")
	quit(1 if failed else 0)
