extends SceneTree

var main: Node
var failed := false
var held := {}


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, copy: String) -> void:
	failed = failed or not ok
	print("[DEPOT] ", "PASS " if ok else "FAIL ", copy)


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
	if data.is_player_save() or data.campaign_checkpoint.is_empty():
		quit(2)
		return
	var digest := FileAccess.get_sha256(data.save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var depot = load("res://scripts/modes/depot.gd")
	if "--resume-depot" in OS.get_cmdline_user_args():
		var saved: Dictionary = depot.read()
		_check(not saved.is_empty(), "Fresh process finds the depot")
		if not saved.is_empty():
			await _return_trip(saved, depot)
	else:
		if FileAccess.file_exists(depot.path()):
			quit(2)
			return
		await _first_trip(depot)
	_check(FileAccess.get_sha256(data.save_path) == digest, "Campaign bytes unchanged")
	if not failed:
		print("[DEPOT] ALL CHECKS PASSED")
	quit(1 if failed else 0)


func _trials() -> void:
	main._modes_btn.grab_focus()
	main._open_arcade("TrialsBtn")
	await _tap(KEY_ENTER)


func _first_trip(depot) -> void:
	await _trials()
	await _tap(KEY_ENTER)
	var game = main._active_scene
	_key(KEY_D, true)
	for tick in 8500:
		if game.stage == game.Stage.SILVERBACK:
			break
		_key(KEY_RIGHT, game.stage == game.Stage.CANOPY)
		_key(KEY_SPACE, game.canopy and game.shortcut == 0 and game.riders[0].height == 0)
		await physics_frame
	for code in held.keys():
		_key(code, false)
	var record: Dictionary = depot.read()
	_check(game.stage == game.Stage.SILVERBACK and not record.is_empty(), "Saved at the boss")
	_check(
		(
			record.get("power_seat") == 0
			and record.get("shortcut", 0) > 0
			and record.get("spills", -1) == game.spills
		),
		"Remember the early route"
	)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_LEFT)
	await _tap(KEY_ENTER)
	_check(
		main._active_scene == null and depot.read() == record, "Abandon without clearing the depot"
	)


func _return_trip(saved: Dictionary, depot) -> void:
	for pair in [false, true]:
		await _trials()
		await _tap(KEY_UP)
		await _tap(KEY_UP)
		_check(
			root.gui_get_focus_owner().name == "DepotBtn", "Reach the checkpoint with Back above"
		)
		await _tap(KEY_ENTER)
		if pair:
			await _tap(KEY_DOWN)
		await _tap(KEY_ENTER)
		var game = main._active_scene
		if not game:
			_check(false, "Launch depot")
			return
		_check(
			game.riders.size() == (2 if pair else 1) and game.stage == game.Stage.SILVERBACK,
			"Choose seats again at the Silverback"
		)
		_check(
			(
				game.shortcut == saved.shortcut
				and game.spills == saved.spills
				and absf(game.clock - saved.clock) < 0.2
			),
			"Resume time and belt credit"
		)
		if not pair:
			await _tap(KEY_ESCAPE)
			await _tap(KEY_RIGHT)
			await _tap(KEY_ENTER)
			_check(game.stage == game.Stage.SILVERBACK and game.boss_hp == 36, "Retry from depot")
			await _tap(KEY_ESCAPE)
			await _tap(KEY_LEFT)
			await _tap(KEY_ENTER)
			continue
		var waited := false
		for tick in 2400:
			var lift: bool = game.stage == game.Stage.LIFT
			_key(KEY_D, true)
			_key(KEY_L, lift and game.age > 5)
			_key(KEY_RIGHT, game.stage == game.Stage.SILVERBACK or game.knocks == 2)
			if lift and game.riders[0].boarded and not game.riders[1].boarded and game.age > 3:
				waited = game.knocks == 0 and FileAccess.file_exists(depot.path())
			if game.stage == game.Stage.HOME:
				break
			await physics_frame
		for code in held.keys():
			_key(code, false)
		_check(waited, "An incomplete lift leaves the bookmark intact")
		_check(
			game.stage == game.Stage.HOME and not FileAccess.file_exists(depot.path()),
			"Two riders free Dot and retire the bookmark"
		)
		# Check handling of an incompatible file using an isolated temporary path.
		var data := root.get_node("GameData")
		var before: String = data.save_path
		data.save_path = before + ".future"
		if FileAccess.file_exists(depot.path()) or not data.Guard.direct_path(depot.path()):
			_check(false, "Need empty test sidecar")
		else:
			var file := FileAccess.open(depot.path(), FileAccess.WRITE)
			file.store_string("SILVERBACK-2 42000 2000 1 3")
			file.close()
			var digest := FileAccess.get_sha256(depot.path())
			_check(
				(
					depot.read().is_empty()
					and not depot.record(game)
					and digest == FileAccess.get_sha256(depot.path())
				),
				"Do not replace a newer depot"
			)
		data.save_path = before
