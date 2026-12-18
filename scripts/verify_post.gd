extends SceneTree

var main: Node
var failed := false
var held := {}
var goal := [1, 1]


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, copy: String) -> void:
	failed = failed or not ok
	print("[POST] ", "PASS " if ok else "FAIL ", copy)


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


func _tap(code: Key) -> void:
	_key(code, true)
	await physics_frame
	_key(code, false)
	for tick in 3:
		await physics_frame


func _run() -> void:
	var data := root.get_node("GameData")
	if data.is_player_save() or FileAccess.file_exists(data.save_path):
		quit(2)
		return
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var team: Dictionary = data.snapshot_modern_campaign_progress()
	for pair in [false, true]:
		main._modes_btn.grab_focus()
		main._open_arcade("TrialsBtn")
		await _tap(KEY_ENTER)
		for i in 6:
			await _tap(KEY_DOWN)
		await _tap(KEY_ENTER)
		await _tap(KEY_DOWN)
		if not pair:
			await _tap(KEY_DOWN)
		await _tap(KEY_ENTER)
		var g = main._active_scene
		if not g or not g.has_method("lift_x"):
			_check(false, "Launch from Field trials")
			break
		_check(g.stamps_enabled == pair, "Choose stamp or ordinary stairs")
		_check(g.riders.size() == (2 if pair else 1), "Seats")
		await _tap(KEY_ESCAPE)
		var time: float = g.clock
		await physics_frame
		_check(g.stopped and g.clock == time, "Pause")
		await _tap(KEY_ESCAPE)
		var seats := root.get_node("SeatInput")
		seats.assign_seat_device(0, 77, true)
		seats._on_joy_connection_changed(77, false)
		await physics_frame
		_check(g.stopped and seats.reassign_mode, "Controller loss stops the clock")
		await _tap(KEY_ENTER)
		_check(not g.stopped and not seats.reassign_mode, "Resume by keyboard")
		await _run_route(g)
		if failed:
			break
		await _tap(KEY_ENTER)
		_check(g.stop == g.Stop.SCHOOL and g.launches == 0 and g.rescues == 0, "Retry starts clean")
		await _tap(KEY_ESCAPE)
		await _tap(KEY_LEFT)
		await _tap(KEY_ENTER)
		_check(root.gui_get_focus_owner().name == "TrialsBtn", "Back to trials")
	_check(
		(
			team == data.snapshot_modern_campaign_progress()
			and not FileAccess.file_exists(data.save_path)
		),
		"No campaign writes"
	)
	if not failed:
		print("[POST] ALL CHECKS PASSED")
	quit(1 if failed else 0)


func _run_route(g) -> void:
	var previous := -1
	var net := false
	goal = [1, 1]
	for tick in 5200:
		if g.stop != previous:
			_check(g.stop == previous + 1, "Reached stop %d in %.2f" % [g.stop, g.clock])
			previous = g.stop
		if g.stop == g.Stop.HOME:
			break
		for r in g.riders:
			if g.stop == g.Stop.LIFT and r.seat == 1 and r.deck > 0 and r.best == 0:
				net = true
			_drive(g, r)
		await physics_frame
	for code in held.keys():
		_key(code, false)
	if g.stop != g.Stop.HOME:
		for r in g.riders:
			print(
				"stuck ",
				g.stop,
				" seat ",
				r.seat,
				" x ",
				r.x,
				" h ",
				r.h,
				" deck ",
				r.deck,
				" target ",
				goal[r.seat]
			)
	_check(g.stop == g.Stop.HOME, "All riders signed after piloting")
	_check(g.parcels == 3 and g.rollers[0] + g.rollers[1] == 3, "One reverse per parcel")
	_check(g.overprints == 1, "A missed timing window recirculates the parcel")
	if g.pair:
		_check(g.rollers[0] > 0 and g.rollers[1] > 0, "Both riders operate the clutches")
	if g.pair:
		_check(g.launches >= 2 and g.assists >= 1, "One rider leaves the spring for another")
		_check(g.misses >= 1 and g.rescues >= 1, "Mistimed drop and partner rescue")
		_check(g.returns >= 1, "Redirect the next shipment")
		_check(net, "Net recovers a rider left below the lift")
	else:
		_check(g.launches == 0 and g.returns == 0, "Ordinary route without a stamp")


func _drive(g, r) -> void:
	var x: float = r.x
	var jump := false
	var fire := false
	match g.stop:
		g.Stop.SCHOOL, g.Stop.CLERK:
			x = 864
			if r.deck >= 0 and r.deck < 3:
				jump = r.x > g.PADS[r.deck] - 10
			if g.pair and g.stop == g.Stop.SCHOOL and g.age < 1.1:
				x = 265
				fire = r.seat == 0 and r.x >= 245 and g.stamp == -1
				jump = false
			if g.pair and g.stop == g.Stop.CLERK:
				if g.age < 2.7:
					x = 245 if r.seat == 0 or g.age > 2.20 else 157
					fire = r.seat == 1 and r.x >= 213 and g.rescues == 0
					jump = false
				elif g.age < 5.65:
					x = 440
					jump = r.deck == 0
					fire = r.deck == 1 and g.stamp != 1
		g.Stop.FOREST:
			x = g.DROPS[g.lane]
		g.Stop.TRAM:
			x = 184
			jump = r.deck == 0 and g.tram_x() < 262
		g.Stop.REVERSE:
			x = g.CLUTCHES[g.parcels]
			if g.overprints == 0:
				fire = (g.age < 0.2 or (g.age > 0.93 and g.age < 1.02)) and not r.fire
			elif g.in_clutch(r.x) and g.in_clutch(g.belt_x) and not g.stripping:
				fire = not g.pair or r.seat == g.parcels % 2 or g.parcels == 2
		g.Stop.LIFT:
			if r.seat == 0 or g.age > 6.0:
				if r.deck >= 0:
					goal[r.seat] = mini(r.deck + 1, g.TOP)
				x = g.lift_x(goal[r.seat], g.age + 0.22)
				jump = r.deck >= 0 and absf(x - r.x) < 177
		g.Stop.SIGN:
			var next: int = g.bolts.find(false)
			x = 880 if next < 0 else g.BOLTS[next]
			fire = next >= 0 and absf(x - r.x) < 36 and not r.fire
		g.Stop.FLIGHT:
			if not r.done:
				jump = r.h + r.vy * 0.11 < g.HEIGHTS[r.rings]
	_key([KEY_A, KEY_J][r.seat], x < r.x - 4)
	_key([KEY_D, KEY_L][r.seat], x > r.x + 4)
	_key([KEY_SPACE, KEY_I][r.seat], jump)
	_key([KEY_RIGHT, KEY_U][r.seat], fire)
