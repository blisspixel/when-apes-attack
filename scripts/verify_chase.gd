extends SceneTree

var main: Node
var failed := false
var held := {}
var slow_time := 0.0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, copy: String) -> void:
	failed = failed or not ok
	print("[CHASE] ", "PASS " if ok else "FAIL ", copy)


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
		if pair:
			await _tap(KEY_DOWN)
		await _tap(KEY_ENTER)
		var game = main._active_scene
		if not game:
			_check(false, "Menu launch")
			break
		_check(game.riders.size() == (2 if pair else 1), "Rider count")
		await _tap(KEY_ESCAPE)
		var clock: float = game.clock
		await physics_frame
		_check(game.stopped and game.clock == clock, "Pause stops truck")
		await _tap(KEY_ESCAPE)
		await _drive(game, pair)
		if failed:
			break
		await _tap(KEY_ENTER)
		_check(game.stage == 0 and game.spills == 0 and not game.canopy, "Fresh retry")
		await _tap(KEY_ESCAPE)
		await _tap(KEY_LEFT)
		await _tap(KEY_ENTER)
		_check(main._active_scene == null, "Return to Arcade")
	_check(
		(
			team == data.snapshot_modern_campaign_progress()
			and not FileAccess.file_exists(data.save_path)
		),
		"No team or disk changes"
	)
	if not failed:
		print("[CHASE] ALL CHECKS PASSED")
	quit(1 if failed else 0)


func _drive(game, pair: bool) -> void:
	var visited := {}
	var missed := false
	var waiting := false
	var missed_window := false
	var last_window := false
	var spills_before := 0
	var warning := -1
	var lead := -1
	var first := -1
	var second := -1
	var held_through := false
	for tick in 12000:
		visited[game.stage] = true
		if game.stage == game.Stage.HOME:
			break
		var lift: bool = game.stage == game.Stage.LIFT
		var boss: bool = game.stage == game.Stage.SILVERBACK
		var belt: bool = game.stage == game.Stage.CANOPY
		if boss and last_window and game.window == 0:
			missed_window = true
		last_window = game.window > 0
		if warning == -1 and game.windup > 0:
			warning = tick
		if second >= 0 and tick == second + 6 and lift:
			held_through = true
		if first == -1 and game.knocks == 1:
			first = tick
		if second == -1 and game.knocks == 2:
			second = tick
		# Hold through both knocks, release, then answer once.
		var answer: bool = lift and (second < 0 or tick < second + 3 or tick > second + 7)
		_key(KEY_D, true)
		_key(KEY_RIGHT, answer or (boss and not pair))
		if pair:
			_key(KEY_L, not lift or game.age > 5)
			_key(KEY_U, belt or boss)
			_key(
				KEY_SPACE,
				belt and game.canopy and game.shortcut == 0 and game.riders[0].height == 0
			)
			_key(KEY_SHIFT, boss and missed_window and game.window > 0)
			if lift and game.age < 3:
				_key(KEY_J, true)
			else:
				_key(KEY_J, false)
			if lift and game.age > 3 and game.riders[0].boarded and not game.riders[1].boarded:
				waiting = true
		if game.spills > spills_before:
			if not missed:
				lead = tick - warning
			spills_before = game.spills
			missed = true
		await physics_frame
	for code in held.keys():
		_key(code, false)
	_check(visited.size() == 6, "All five legs and exit in %.2f s" % game.clock)
	_check(missed, "Recovered after a spill")
	_check(warning >= 0 and lead >= 51 and lead <= 55, "Orange warning %d ticks" % lead)
	_check(first >= 0 and second - first == 16, "Two distinct knocks")
	_check(game.age == 0 and held_through, "Fresh reply required after knocks")
	if pair:
		_check(game.power_seat == 1 and game.shortcut > 0, "P2 powers belt for P1")
		_check(game.stole and missed_window, "Wheelie after missed ring")
		_check(waiting, "Lift waits for second rider")
		_check(game.clock < slow_time, "Canopy saves time")
	else:
		slow_time = game.clock
		_check(not game.canopy and game.shortcut == 0, "Low road stays open")
		_check(not game.stole and game.boss_hp == 0, "Regular damage works")
