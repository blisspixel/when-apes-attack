extends SceneTree
## Drive the shipped campaign with ordinary title, twin-stick and shop input.
## Read scene state for targeting and assertions. Do not mutate the world.

var main: Node
var data: Node
var seats: Node
var team := false
var failed := false
var keys := {}
var last_axis := {}
var pair_size := 1


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, copy: String) -> void:
	failed = failed or not ok
	print("[CAMPAIGN] ", "PASS " if ok else "FAIL ", copy)


func _axis(seat: int, axis: JoyAxis, value: float) -> void:
	var id := seat * 10 + axis
	if absf(last_axis.get(id, 0.0) - value) < 0.005:
		return
	last_axis[id] = value
	var e := InputEventJoypadMotion.new()
	e.device = seat + 4
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)


func _key(key: Key, down: bool) -> void:
	if keys.get(key, false) == down:
		return
	keys[key] = down
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.keycode = key
	e.pressed = down
	Input.parse_input_event(e)


func _release() -> void:
	for key in keys.keys():
		_key(key, false)
	for seat in pair_size:
		for axis in [JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
			_axis(seat, axis, 0)
	last_axis.clear()
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	Input.flush_buffered_events()
	await process_frame
	_key(code, false)
	Input.flush_buffered_events()
	for i in 4:
		await process_frame


func _run() -> void:
	data = root.get_node("GameData")
	seats = root.get_node("SeatInput")
	if (
		data.is_player_save()
		or FileAccess.file_exists(data.save_path)
		or FileAccess.file_exists(data.save_path + ".bak")
	):
		quit(2)
		return
	team = "--pair" in OS.get_cmdline_user_args()
	pair_size = 2 if team else 1
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for id in pair_size:
		seats.assign_seat_device(id, id + 4, true)
	if team:
		await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	for idx in 6:
		if not await _act(idx):
			_check(
				false,
				(
					"Act %d, kills %d, lives %d, health %d"
					% [idx + 1, data.stage_kills, data.lives, data.health]
				)
			)
			break
		if idx == 1 and not await _road():
			_check(false, "Road")
			break
	if not failed:
		_check(data.cleared_stages.size() == 6, "All acts recorded")
		await _tap(KEY_ENTER)
		_check(main._active_scene == null, "Victory returns to title")
	if not failed:
		print("[CAMPAIGN] ALL CHECKS PASSED")
	quit(1 if failed else 0)


func _act(idx: int) -> bool:
	var scene = main._active_scene
	if not scene or not scene.has_method("is_stage_cleared"):
		return false
	var saw_boss := false
	var goal: int = data.STAGES[idx].kills_goal
	var checkpoint: Dictionary = data.parse_save_from_path(data.save_path).campaign_checkpoint
	_check(
		(
			data.stage_index == idx
			and checkpoint.get("stage_index", -1) == idx
			and data.coop_mode == team
		),
		"Act %d checkpoint, %d rider(s)" % [idx + 1, pair_size]
	)
	for tick in 60 * 125:
		if scene._cutscene.is_active():
			_release()
			await _tap(KEY_SPACE)
			continue
		if scene._hud.is_gameover_or_victory_open() or scene._hud.is_shop_open():
			break
		if scene._game_over:
			await process_frame
			continue
		saw_boss = saw_boss or scene._mid_boss_spawned or scene._boss_spawned
		for seat in pair_size:
			var p = scene._player if seat == 0 else scene._player2
			_drive(p, seat, scene)
		Input.flush_buffered_events()
		await physics_frame
	_release()
	var focus := root.gui_get_focus_owner()
	var expected := "VictoryMenuBtn" if idx == 5 else "ShopNextBtn"
	if not scene.is_stage_cleared() or not focus or focus.name != expected:
		print(
			"Stopped at ",
			focus,
			" x=",
			scene._player.position,
			" mid=",
			scene._mid_boss_alive,
			" cores=",
			scene._cores_remaining
		)
		return false
	var quota: bool = idx == 5 or data.stage_kills >= goal
	_check(
		saw_boss and quota and scene._cores_remaining == 0 and not scene._mid_boss_alive,
		(
			"Act %d objective and boss, %d kills, %d lives, score %d"
			% [idx + 1, data.stage_kills, data.lives, data.score]
		)
	)
	if idx != 5:
		await _tap(KEY_ENTER)
	return true


func _road() -> bool:
	var race = main._active_scene
	if not race or not race.has_method("place"):
		return false
	await _tap(KEY_SPACE)
	for tick in range(60 * 115):
		if race.state == race.State.FINISHED:
			break
		await physics_frame
	for seat in pair_size:
		_check(race.racers[seat].finish_time > 0, "Road finish P%d" % (seat + 1))
	await _tap(KEY_ENTER)
	return main._active_scene != race


func _drive(p: CharacterBody2D, seat: int, scene: Node) -> void:
	var origin := p.position + Vector2(0, -10)
	var best := INF
	var aim := Vector2.ZERO
	var move := 0.0
	var target_x := minf(1400, scene.get_exit_x() * 0.42) + seat * 100
	var core := false
	for enemy in get_nodes_in_group("enemies"):
		var delta: Vector2 = enemy.position - origin
		if delta.length() < best:
			best = delta.length()
			aim = delta
	if scene._cores_remaining > 0:
		for prop in get_nodes_in_group("damageable_props"):
			if prop.prop_kind != "core":
				continue
			var delta: Vector2 = prop.position - origin
			if delta.length() < best or (not core and best > 240):
				best = delta.length()
				aim = delta
				core = true
				target_x = prop.position.x - 104
	if not core and best < 155:
		target_x = origin.x - signf(aim.x) * 200
	if scene._cores_remaining > 0 and not core and best > 220:
		target_x = 1240
	if scene.is_stage_cleared():
		move = 1
	else:
		target_x = clampf(target_x, 123, scene.get_exit_x() - 90)
		move = clampf((target_x - origin.x) / 55, -1, 1)
	var dash: bool = (
		p.get_dash_cooldown() <= 0
		and (absf(target_x - origin.x) > 175 or best < 88 or scene.is_stage_cleared())
	)
	_key(KEY_SHIFT if seat == 0 else KEY_O, dash)
	_key(KEY_SPACE if seat == 0 else KEY_I, best < 120 and p.is_on_floor() and not dash)
	aim = aim.normalized()
	_axis(seat, JOY_AXIS_LEFT_X, move)
	_axis(seat, JOY_AXIS_RIGHT_X, aim.x)
	_axis(seat, JOY_AXIS_RIGHT_Y, aim.y)
