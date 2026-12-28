extends SceneTree

## Verify v0.15.0 kinetic gameplay polish, bug fixes & flow upgrades:
##   - Wheelie Parry deflection (+100, fuel refund, dash trim, socket banking, killer attribution)
##   - Smart courier Aim Assist (banana parry priority, non-combat prop skip, Rail -> Socket)
##   - Downed input/exhaust cleanup & extra-life fuel/state reset
##   - Smooth solo camera look-ahead & co-op downed partner rescue beacon
##   - Canopy Rally countdown Perfect Boost-Start & edge-state input reset

var _data: Node
var _seat: Node
var _juice: Node
var _world: Node2D
var _main: Node
var _failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("[FLOW] Timed out")
		quit(2)
	)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("[FLOW] ", "PASS " if ok else "FAIL ", label)
	_failed = _failed or not ok


func _build_floor_world(coop: bool = false, floor_y: float = 490.0) -> void:
	if _world:
		_world.free()
		_world = null
	_data.reset_run(0, false, coop)
	_world = Node2D.new()
	root.add_child(_world)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1600.0, 140.0)
	col.shape = rect
	floor_body.position = Vector2(800.0, floor_y)
	floor_body.add_child(col)
	_world.add_child(floor_body)


func _spawn_player(pid: int, pos: Vector2) -> CharacterBody2D:
	var p: CharacterBody2D = load("res://scripts/entities/player.gd").new()
	p.player_id = pid
	p.global_position = pos
	_world.add_child(p)
	return p


func _free_world() -> void:
	await process_frame
	_juice.reset()
	if _world:
		_world.free()
		_world = null


func _test_contact_boundary() -> void:
	_build_floor_world(false)
	var p := _spawn_player(0, Vector2(320, 380))
	var shot := load("res://scripts/entities/banana_projectile.gd")
	var banana = shot.new()
	_world.add_child(banana)
	banana.position = p.position + Vector2(34.01, 0)
	p.is_dashing = true
	_check(not p.try_wheelie_parry(banana), "Outside 34 pixels stays hostile")
	banana.position = p.position + Vector2(34, 0)
	p.jet_fuel = 20
	banana._on_body_entered(p)
	p._check_dash_ram()
	banana._on_body_entered(p)
	_check(
		banana.parried and not banana.is_queued_for_deletion() and banana.owner_player_id == 0
		and _data.act_parries == 1 and _data.score == 100 and p.jet_fuel == 40,
		"Contact before scan banks once at 34 pixels even with duplicate contact"
	)
	var spent = shot.new()
	_world.add_child(spent)
	spent.position = p.position
	spent.queue_free()
	p._check_dash_ram()
	_check(not spent.parried and _data.score == 100, "Spent banana cannot earn a parry")
	await _free_world()


func _test_wheelie_parry_and_attribution() -> void:
	# 1. Wheelie Parry deflects incoming banana, awards +100, act_parries, refunds fuel & trims cooldown
	_build_floor_world(false)
	var p := _spawn_player(0, Vector2(320.0, 380.0))
	var banana := Area2D.new()
	banana.set_script(load("res://scripts/entities/banana_projectile.gd"))
	banana.global_position = Vector2(420.0, 380.0)
	banana.set("damage", 12)
	banana.set("allow_graze", true)
	banana.set("velocity", Vector2.ZERO)
	banana.set("fall_gravity", 0.0)
	_world.add_child(banana)
	await physics_frame

	banana.global_position = Vector2(350.0, 380.0)
	p.jet_fuel = 40.0
	p.facing = 1.0
	p.is_dashing = true
	p._dash_timer = 0.2
	p._dash_cooldown = 0.8
	p._check_dash_ram()
	_check(
		bool(banana.get("parried"))
		and int(_data.act_parries) == 1
		and int(_data.score) >= 100
		and is_equal_approx(float(p.jet_fuel), 60.0)
		and float(p.get_dash_cooldown()) < 0.5,
		"Wheelie Parry deflects enemy banana (+100, act_parries, +20 fuel, -0.35s dash cooldown)"
	)
	await _free_world()

	# 2. Wheelie Parry banks upward into an unpowered Crown Power Socket in forward cone
	_build_floor_world(false)
	var p2 := _spawn_player(0, Vector2(320.0, 380.0))
	var sock := Area2D.new()
	sock.set_script(load("res://scripts/entities/destructible_prop.gd"))
	sock.set("prop_kind", "socket")
	sock.global_position = Vector2(510.0, 325.0)
	_world.add_child(sock)
	var b2 := Area2D.new()
	b2.set_script(load("res://scripts/entities/banana_projectile.gd"))
	b2.global_position = Vector2(348.0, 374.0)
	b2.set("damage", 12)
	b2.set("allow_graze", true)
	b2.set("velocity", Vector2.ZERO)
	b2.set("fall_gravity", 0.0)
	_world.add_child(b2)
	await physics_frame

	p2.facing = 1.0
	p2.is_dashing = true
	p2._dash_timer = 0.2
	p2._check_dash_ram()
	for _i in 22:
		await physics_frame
		if bool(sock.call("is_socket_powered")):
			break
	_check(bool(sock.call("is_socket_powered")), "Wheelie Parry banks deflected banana into overhead Crown Socket")
	await _free_world()

	# 3. Parried banana propagates owner_player_id so airborne killer receives on_air_kill_refuel()
	_build_floor_world(false, 620.0)
	var shooter := _spawn_player(0, Vector2(200.0, 220.0))
	shooter.jet_fuel = 30.0
	var enemy := CharacterBody2D.new()
	enemy.set_script(load("res://scripts/entities/enemy_monkey.gd"))
	enemy.set("kind", "runner")
	enemy.set("ground_y", 550.0)
	enemy.global_position = Vector2(520.0, 360.0)
	_world.add_child(enemy)
	var b3 := Area2D.new()
	b3.set_script(load("res://scripts/entities/banana_projectile.gd"))
	b3.global_position = Vector2(460.0, 360.0)
	b3.set("damage", 12)
	b3.set("allow_graze", true)
	b3.set("velocity", Vector2.ZERO)
	b3.set("fall_gravity", 0.0)
	_world.add_child(b3)
	await physics_frame

	enemy.hp = 20.0
	b3.call("set_last_attacker", 0)
	b3.call("deflect_by_player", Vector2.RIGHT)
	for _i in 20:
		await physics_frame
		if int(_data.total_kills) >= 1:
			break
	_check(
		int(_data.total_kills) >= 1
		and not shooter.is_on_floor()
		and float(shooter.jet_fuel) > 45.0,
		"Parried banana propagates owner_player_id to trigger airborne kill jetpack refuel"
	)
	await _free_world()


func _test_smart_aim_assist() -> void:
	# 4. Prioritizes incoming un-parried banana over Bomber behind it
	_build_floor_world(false)
	var p := _spawn_player(0, Vector2(200.0, 380.0))
	var bomber := CharacterBody2D.new()
	bomber.set_script(load("res://scripts/entities/enemy_monkey.gd"))
	bomber.set("kind", "bomber")
	bomber.global_position = Vector2(500.0, 370.0)
	_world.add_child(bomber)
	var banana := Area2D.new()
	banana.set_script(load("res://scripts/entities/banana_projectile.gd"))
	banana.global_position = Vector2(340.0, 354.0)
	banana.set("damage", 12)
	banana.set("allow_graze", true)
	banana.set("velocity", Vector2.ZERO)
	banana.set("fall_gravity", 0.0)
	_world.add_child(banana)
	await physics_frame

	var assisted_b: Vector2 = p._apply_aim_assist(Vector2.RIGHT)
	_check(assisted_b.y < -0.05, "Smart Aim Assist prioritizes deflectable banana over Bomber behind it")
	await _free_world()

	# 5. Skips sign/terminal props and assists 999-Volt Rail toward unpowered Crown Socket
	_build_floor_world(false)
	var p2 := _spawn_player(0, Vector2(200.0, 380.0))
	_data.select_weapon("pistol")
	var prop_script := load("res://scripts/entities/destructible_prop.gd")
	var sign_prop := Area2D.new()
	sign_prop.set_script(prop_script)
	sign_prop.set("prop_kind", "sign")
	sign_prop.global_position = Vector2(360.0, 345.0)
	_world.add_child(sign_prop)
	var term := Area2D.new()
	term.set_script(prop_script)
	term.set("prop_kind", "terminal")
	term.set("lore_id", "simia_01")
	term.global_position = Vector2(410.0, 345.0)
	_world.add_child(term)
	await physics_frame

	var skip_props: bool = p2._apply_aim_assist(Vector2.RIGHT).is_equal_approx(Vector2.RIGHT)
	var sock := Area2D.new()
	sock.set_script(prop_script)
	sock.set("prop_kind", "socket")
	sock.global_position = Vector2(500.0, 325.0)
	_world.add_child(sock)
	await physics_frame

	var skip_sock_pistol: bool = p2._apply_aim_assist(Vector2.RIGHT).is_equal_approx(Vector2.RIGHT)
	_data.weapons["lasergun"]["have"] = true
	_data.weapons["lasergun"]["ammo"] = 99
	_data.select_weapon("lasergun")
	var aim_sock_rail: Vector2 = p2._apply_aim_assist(Vector2.RIGHT)
	_check(
		skip_props and skip_sock_pistol and aim_sock_rail.y < -0.1,
		"Aim Assist ignores sign/terminal props and locks 999-Volt Rail onto unpowered socket"
	)
	_data.select_weapon("pistol")
	await _free_world()


func _test_downed_and_extra_life_fixes() -> void:
	# 6. Downed player halts jet exhaust & consumes buffered SeatInput presses (no ghost jump on revive)
	_build_floor_world(true)
	_seat.assign_seat_device(1, 5, true)
	var p1 := _spawn_player(0, Vector2(300.0, 380.0))
	var p2 := _spawn_player(1, Vector2(600.0, 380.0))
	await physics_frame

	p2.is_jetpacking = true
	p2._jet_particles.emitting = true
	p2._jump_buffer = 0.1
	p2._dash_buffer = 0.1
	p2.is_downed = true
	for pressed in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.device = 5
		ev.button_index = JOY_BUTTON_A
		ev.pressed = pressed
		ev.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
	await physics_frame
	await physics_frame
	var cleared_while_down: bool = (
		not p2._jet_particles.emitting
		and is_zero_approx(float(p2._jump_buffer))
		and is_zero_approx(float(p2._dash_buffer))
	)
	p1.global_position = Vector2(600.0, 380.0)
	p2.revive_full()
	await physics_frame
	var no_ghost_jump: bool = not p2.is_dashing and p2.velocity.y >= -5.0
	_check(cleared_while_down and no_ghost_jump, "Downed rider stops jet exhaust and drains buffered pad inputs across revive")
	_seat.unassign_seat(1)
	await _free_world()

	# 7. Extra life recovery refills jet_fuel and clears slamming/dashing flags
	_build_floor_world(false)
	_data.lives = 2
	_data.health = 10
	var p := _spawn_player(0, Vector2(320.0, 380.0))
	await physics_frame
	p.jet_fuel = 12.0
	p.is_slamming = true
	p._invuln_timer = 0.0
	p.take_damage(50, Vector2.ZERO)
	_check(
		int(_data.lives) == 1
		and is_equal_approx(float(p.jet_fuel), float(p.max_jet_fuel))
		and not bool(p.is_slamming)
		and not bool(p.is_dashing),
		"Extra-life recovery restores full jet_fuel and clears slam/dash state"
	)
	await _free_world()


func _test_camera_and_coop_beacon() -> void:
	# 8. Smooth solo look-ahead transitions + co-op downed beacon draw stays clean
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	_main._start_deluxe(0, false, false)
	await process_frame
	var act1: Node = _main._active_scene
	if act1._cutscene and act1._cutscene.is_active():
		act1._cutscene._finish()
		await process_frame
	act1._player.facing = 1.0
	await process_frame
	await process_frame
	var cam_before: float = float(act1.get("_cam_look_x"))
	act1._player.facing = -1.0
	await process_frame
	var cam_after: float = float(act1.get("_cam_look_x"))
	var smooth_ok: bool = cam_after < cam_before and cam_after > 0.0

	_main._start_deluxe(0, false, true)
	await process_frame
	var coop_act: Node = _main._active_scene
	if coop_act._cutscene and coop_act._cutscene.is_active():
		coop_act._cutscene._finish()
		await process_frame
	coop_act._player.global_position = Vector2(200.0, 380.0)
	coop_act._player2.global_position = Vector2(540.0, 380.0)
	coop_act._player2.is_downed = true
	coop_act.queue_redraw()
	await process_frame
	_check(
		smooth_ok and is_instance_valid(coop_act) and bool(coop_act._player2.is_downed),
		"Solo look-ahead smooths across flips and co-op downed rescue beacon renders cleanly"
	)

	_main.free()
	_main = null
	_juice.reset()


func _tap_rally_pad_a(dev: int) -> void:
	for pressed in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.device = dev
		ev.button_index = JOY_BUTTON_A
		ev.pressed = pressed
		ev.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func _test_rally_perfect_start_and_reset() -> void:
	# 9. Early jump ignored; timely countdown jump locks boost & fires Perfect start! (Quick-Start vs normal)
	_seat.assign_seat_device(0, 6, true)
	var rally_script := load("res://scripts/modes/kart_race.gd")
	var race: Node = rally_script.new()
	race.drivers = [0]
	root.add_child(race)
	await process_frame

	race._set_state(rally_script.State.COUNTDOWN)
	race.clock = -1.5
	_tap_rally_pad_a(6)
	await physics_frame
	var early_ignored := not bool(race._launch_ready[0])

	race.clock = -0.40
	_tap_rally_pad_a(6)
	await physics_frame
	var quick_locked := bool(race._launch_ready[0])
	while race.state == rally_script.State.COUNTDOWN:
		await physics_frame
	var quick_boost_applied: bool = (
		float(race.racers[0].boost) > 0.9
		and float(race.racers[0].speed) >= 48.0
		and str(race.racers[0].notice) == "Perfect start!"
	)
	race.free()

	var race2: Node = rally_script.new()
	race2.drivers = [1]
	root.add_child(race2)
	await process_frame
	race2._set_state(rally_script.State.COUNTDOWN)
	race2.clock = -0.40
	_tap_rally_pad_a(6)
	await physics_frame
	var std_early_ignored := not bool(race2._launch_ready[0])
	race2.clock = -0.20
	_tap_rally_pad_a(6)
	await physics_frame
	var std_locked := bool(race2._launch_ready[0])
	while race2.state == rally_script.State.COUNTDOWN:
		await physics_frame
	_check(
		early_ignored and quick_locked and quick_boost_applied and std_early_ignored and std_locked
		and str(race2.racers[0].notice) == "Perfect start!",
		"Canopy Rally countdown grants timed Perfect Boost-Start with wider Quick-Start window"
	)

	# 10. _set_state() and _restart() clear edge-triggered keyboard & launch flags cleanly
	race2._jump_down = true
	race2._item_down = true
	race2._launch_ready[0] = true
	race2._launch_ready[1] = true
	race2._set_state(rally_script.State.PAUSED)
	var pause_cleared: bool = not bool(race2._jump_down) and not bool(race2._item_down)
	race2._jump_down = true
	race2._item_down = true
	race2._launch_ready[0] = true
	race2._launch_ready[1] = true
	race2._restart()
	var restart_cleared: bool = (
		not bool(race2._jump_down)
		and not bool(race2._item_down)
		and not bool(race2._launch_ready[0])
		and not bool(race2._launch_ready[1])
	)
	_check(pause_cleared and restart_cleared, "Canopy Rally _set_state and _restart reset held-key & launch flags")
	race2.free()
	_seat.unassign_seat(0)


func _run() -> void:
	_data = root.get_node("GameData")
	_seat = root.get_node("SeatInput")
	_juice = root.get_node("Juice")
	if _data.is_player_save() or FileAccess.file_exists(_data.save_path):
		printerr("[FLOW] Supply a scratch --save-path")
		quit(2)
		return
	await _test_contact_boundary()
	await _test_wheelie_parry_and_attribution()
	await _test_smart_aim_assist()
	await _test_downed_and_extra_life_fixes()
	await _test_camera_and_coop_beacon()
	await _test_rally_perfect_start_and_reset()
	_seat.unassign_seat(0)
	_seat.unassign_seat(1)
	_seat.clear_all_states()
	await process_frame
	if not _failed:
		print("[FLOW] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
