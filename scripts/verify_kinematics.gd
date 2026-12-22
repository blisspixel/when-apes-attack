extends SceneTree

## Verify variable jump height, apex hang-time preview alignment, 100 ms dash buffer,
## close-call graze, phase-continuous AudioEngine DSP, and live Act 2/3/5/6 setpieces (0.11.0).

var _data: Node
var _main: Node
var _world: Node2D
var _failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("[KINEMATICS] Timed out")
		quit(2)
	)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("[KINEMATICS] ", "PASS " if ok else "FAIL ", label)
	_failed = _failed or not ok


func _build_floor_world() -> void:
	if _world:
		_world.free()
	_data.reset_run(0, false, false)
	_world = Node2D.new()
	root.add_child(_world)
	var floor_body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1280, 80)
	col.shape = rect
	floor_body.position = Vector2(640, 460)
	floor_body.add_child(col)
	_world.add_child(floor_body)


func _spawn_player(pos: Vector2) -> CharacterBody2D:
	var p: CharacterBody2D = load("res://scripts/entities/player.gd").new()
	p.player_id = 0
	p.position = pos
	_world.add_child(p)
	return p


func _measure_jump(hold_ticks: int) -> float:
	_build_floor_world()
	var p := _spawn_player(Vector2(300, 387))
	await physics_frame
	var min_y: float = p.position.y
	Input.action_press("jump")
	for tick in range(36):
		if tick == hold_ticks:
			Input.action_release("jump")
		await physics_frame
		min_y = minf(min_y, p.position.y)
	Input.action_release("jump")
	return min_y


func _test_variable_jump_and_apex() -> void:
	_data.controls.toggle = [false, false]
	var tap_apex := await _measure_jump(3)
	var hold_apex := await _measure_jump(24)
	_check(
		hold_apex <= tap_apex - 25.0,
		"Holding jump climbs noticeably higher than short tap (%.1f vs %.1f)" % [hold_apex, tap_apex]
	)

	# Synchronized Act 1 preview arc vs actual player 27-frame canonical hover
	_build_floor_world()
	var encounter: Node2D = load("res://scripts/modes/act1_encounter.gd").new()
	encounter.set("ground_y", 420.0)
	encounter.set("gravity_scale", 1.0)
	_world.add_child(encounter)
	var p := _spawn_player(Vector2(312, 387))
	p.velocity = Vector2(p.BASE_SPEED * 0.85, 0.0)
	await physics_frame
	var actual_min_y: float = p.position.y
	Input.action_press("move_right")
	Input.action_press("jump")
	for tick in range(60):
		await physics_frame
		actual_min_y = minf(actual_min_y, p.position.y)
		if tick == 27:
			Input.action_release("jump")
	Input.action_release("move_right")
	Input.action_release("jump")
	var preview_y: float = float(encounter.get("preview_hover_apex_y"))
	_check(
		absf(actual_min_y - preview_y) <= 3.0,
		"Act 1 preview apex matches player physics within 3 px (actual=%.2f preview=%.2f err=%.2f)" % [actual_min_y, preview_y, absf(actual_min_y - preview_y)]
	)


func _test_dash_buffer_and_graze() -> void:
	_build_floor_world()
	var p := _spawn_player(Vector2(240, 387))
	await physics_frame
	p._dash_cooldown = 0.05 # 3 physics frames remaining
	Input.action_press("dash")
	await physics_frame
	Input.action_release("dash")
	for _i in 4:
		await physics_frame
	_check(p.is_dashing, "100 ms dash buffer triggers Wheelie Dash once cooldown clears")

	# Close-call graze while dashing past an unparried banana without taking a hit
	var score_before: int = _data.score
	p.jet_fuel = 40.0
	var b := Area2D.new()
	b.set_script(load("res://scripts/entities/banana_projectile.gd"))
	b.global_position = p.global_position + Vector2(18, -44)
	b.set("velocity", Vector2.ZERO)
	b.set("fall_gravity", 0.0)
	_world.add_child(b)
	await physics_frame
	await physics_frame
	var grazed: bool = bool(b.get("grazed"))
	_check(
		grazed and _data.score == score_before + 35 and p.jet_fuel > 50.0,
		"Dashing past enemy banana awards one Close Call +35 and fuel refund"
	)
	await physics_frame
	await physics_frame
	_check(_data.score == score_before + 35, "Close Call never double-counts")
	_world.free()
	_world = null


func _test_audio_dsp_and_elevator_track() -> void:
	var audio := root.get_node("AudioEngine")
	_check(
		_data.STAGES[4]["music"] == "elevator" and audio.TRACKS.has("elevator"),
		"Act 5 Orbital Elevator uses dedicated elevator hold track"
	)
	audio._music_beat_pos = 12.4
	audio._advance_music_beat(140.0)
	var after_low: float = float(audio._music_beat_pos)
	audio._advance_music_beat(148.4)
	var after_high: float = float(audio._music_beat_pos)
	_check(
		after_low > 12.4 and after_high > after_low and (after_high - 12.4) < 0.002,
		"Floating-point beat accumulator advances continuously without modulo clicks"
	)


func _test_live_act_setpieces() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	# Act 2 parachute cargo save
	_main._start_deluxe(1, false, false)
	await process_frame
	var act2: Node = _main._active_scene
	act2._hud.hide_stage_intro()
	act2._forest_parcel_active = true
	act2._forest_parcel_pos = act2._player.global_position
	var score0: int = _data.score
	var ban0: int = _data.bananas
	await process_frame
	_check(
		not act2._forest_parcel_active and _data.score == score0 + 250 and _data.bananas == ban0 + 3,
		"Act 2 parachute cargo catch awards +250 score and +3 bananas"
	)

	# Act 3 overhead City Mail Tram movement
	_main._start_deluxe(2, false, false)
	await process_frame
	var act3: Node = _main._active_scene
	act3._hud.hide_stage_intro()
	var tram0: float = float(act3._tram_x)
	for _i in 6:
		await process_frame
	_check(float(act3._tram_x) > tram0, "Act 3 skyway Mail Tram glides overhead")

	# Act 5 Elevator hold track & rising floor counter
	_main._start_deluxe(4, false, false)
	await process_frame
	var act5: Node = _main._active_scene
	act5._hud.hide_stage_intro()
	var audio := root.get_node("AudioEngine")
	_check(audio._current_track == "elevator" and int(act5._elevator_floor) >= 1, "Act 5 activates elevator music and floor counter")

	# 2P co-op wall-edge spawn clearance regression check
	_main._start_deluxe(0, false, true)
	await process_frame
	var act1: Node = _main._active_scene
	if act1._cutscene and act1._cutscene.is_active():
		act1._cutscene._finish()
	act1._hud.hide_stage_intro()
	act1._player.global_position = Vector2(340.0, 380.0)
	act1._player2.global_position = Vector2(42.0, 380.0)
	var min_clear := INF
	for _i in 30:
		var sx := float(act1._pick_safe_enemy_spawn_x(2240.0))
		min_clear = minf(min_clear, minf(absf(sx - 340.0), absf(sx - 42.0)))
	_check(min_clear >= 280.0, "Co-op wall-edge enemy spawns stay >= 280 px clear of both players (min=%.1f)" % min_clear)

	_main._show_menu()
	await process_frame
	_main.free()
	_main = null


func _run() -> void:
	_data = root.get_node("GameData")
	if _data.is_player_save() or FileAccess.file_exists(_data.save_path):
		printerr("[KINEMATICS] Supply a scratch --save-path")
		quit(2)
		return
	await _test_variable_jump_and_apex()
	await _test_dash_buffer_and_graze()
	_test_audio_dsp_and_elevator_track()
	await _test_live_act_setpieces()
	if not _failed:
		print("[KINEMATICS] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
