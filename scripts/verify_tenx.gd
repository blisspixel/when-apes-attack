extends SceneTree

## Verify Campaign Crown Power Sockets, tactile wheelchair foley cues,
## Scrap Shop Act Scorecard & rank calculation, Team Heal assist tracking,
## and in-memory per-act metric resets (0.13.0).

var _data: Node
var _audio: Node
var _juice: Node
var _world: Node2D
var _main: Node
var _failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("[TENX] Timed out")
		quit(2)
	)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("[TENX] ", "PASS " if ok else "FAIL ", label)
	_failed = _failed or not ok


func _build_floor_world(coop: bool = false) -> void:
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
	rect.size = Vector2(1280.0, 140.0)
	col.shape = rect
	floor_body.position = Vector2(640.0, 490.0)
	floor_body.add_child(col)
	_world.add_child(floor_body)


func _spawn_player(pid: int, pos: Vector2) -> CharacterBody2D:
	var p: CharacterBody2D = load("res://scripts/entities/player.gd").new()
	p.player_id = pid
	p.global_position = pos
	_world.add_child(p)
	return p


func _test_crown_power_sockets() -> void:
	_build_floor_world(false)
	var prop_script := load("res://scripts/entities/destructible_prop.gd")
	var sock := Area2D.new()
	sock.set_script(prop_script)
	sock.set("prop_kind", "socket")
	sock.global_position = Vector2(500.0, 260.0)
	var hits := [0]
	sock.socket_powered.connect(func(_pos: Vector2) -> void: hits[0] += 1)
	_world.add_child(sock)
	await physics_frame

	sock.take_damage(16.0, Vector2.RIGHT, "pistol")
	var ignored_pistol: bool = not bool(sock.call("is_socket_powered")) and hits[0] == 0
	sock.take_damage(16.0, Vector2.RIGHT, "banana_parry")
	_check(
		ignored_pistol and bool(sock.call("is_socket_powered")) and hits[0] == 1,
		"Crown Power Socket ignores pistol hits and charges on banana_parry"
	)

	var sock2 := Area2D.new()
	sock2.set_script(prop_script)
	sock2.set("prop_kind", "socket")
	sock2.global_position = Vector2(720.0, 260.0)
	_world.add_child(sock2)
	await physics_frame
	sock2.take_damage(28.0, Vector2.RIGHT, "lasergun")
	_check(bool(sock2.call("is_socket_powered")), "999-Volt Rail activates Crown Power Socket directly")

	# End-to-end live beam test: firing the 999-Volt Rail hits power_sockets AND preserves banana owner_player_id.
	var sock_beam := Area2D.new()
	sock_beam.set_script(prop_script)
	sock_beam.set("prop_kind", "socket")
	sock_beam.global_position = Vector2(540.0, 368.0)
	_world.add_child(sock_beam)
	var rail_banana := Area2D.new()
	rail_banana.set_script(load("res://scripts/entities/banana_projectile.gd"))
	rail_banana.global_position = Vector2(460.0, 368.0)
	rail_banana.set("damage", 12)
	rail_banana.set("allow_graze", true)
	rail_banana.set("velocity", Vector2.ZERO)
	rail_banana.set("fall_gravity", 0.0)
	_world.add_child(rail_banana)
	var rail_player := _spawn_player(0, Vector2(300.0, 380.0))
	rail_player.facing = 1.0
	rail_player.aim_dir = Vector2.RIGHT
	await physics_frame
	rail_player.call("_fire_laser_beam", rail_player.global_position + Vector2(26.0, -12.0), 28.0, Color(0.0, 0.96, 1.0))
	_check(
		bool(sock_beam.call("is_socket_powered"))
		and bool(rail_banana.get("parried"))
		and int(rail_banana.get("owner_player_id")) == 0,
		"999-Volt Rail beam powers Crown Power Socket live and assigns banana owner_player_id"
	)

	var sock3 := Area2D.new()
	sock3.set_script(prop_script)
	sock3.set("prop_kind", "socket")
	sock3.global_position = Vector2(920.0, 340.0)
	_world.add_child(sock3)
	var banana := Area2D.new()
	banana.set_script(load("res://scripts/entities/banana_projectile.gd"))
	banana.global_position = Vector2(860.0, 340.0)
	banana.set("damage", 12)
	banana.set("allow_graze", true)
	banana.set("velocity", Vector2.ZERO)
	banana.set("fall_gravity", 0.0)
	_world.add_child(banana)
	await physics_frame
	var parries0: int = int(_data.act_parries)
	banana.deflect_by_player(Vector2.RIGHT)
	for _i in 10:
		await physics_frame
		if bool(sock3.call("is_socket_powered")):
			break
	_check(
		bool(sock3.call("is_socket_powered")) and int(_data.act_parries) == parries0 + 1,
		"Deflected enemy banana flies into socket and records act_parries"
	)
	_juice.reset()
	_world.free()
	_world = null


func _test_act1_socket_reward() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	_main._start_deluxe(0, false, false)
	await process_frame
	var act1: Node = _main._active_scene
	if act1._cutscene and act1._cutscene.is_active():
		act1._cutscene._finish()
	act1._hud.hide_stage_intro()
	act1._player.jet_fuel = 15.0
	var score0: int = int(_data.score)
	var sockets := get_nodes_in_group("power_sockets")
	var ok_spawn := not sockets.is_empty()
	if ok_spawn:
		sockets[0].call("power_from_banana")
	await physics_frame
	await physics_frame
	_check(
		ok_spawn and int(_data.act_sockets) >= 1 and int(_data.score) >= score0 + 250 and float(act1._player.jet_fuel) >= float(act1._player.max_jet_fuel) - 1.0,
		"Act 1 Crown Power Socket refuels jetpack, awards +250, and increments act_sockets"
	)
	_main._show_menu()
	await process_frame
	_main.free()
	_main = null
	_juice.reset()


func _test_foley_and_wheelchair_feedback() -> void:
	_check(
		_audio._synth_cache.has("reply")
		and _audio._synth_cache.has("chirp")
		and _audio._synth_cache.has("sputter")
		and _audio._synth_cache["reply"].data.size() > 0,
		"AudioEngine builds offline reply, chirp, and sputter synth cues"
	)

	_build_floor_world(false)
	var p := _spawn_player(0, Vector2(300.0, 320.0))
	p.jet_fuel = 10.0
	await physics_frame
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	Input.action_release("jump")
	_check(float(p._sputter_cd) > 0.0, "Low-fuel jetpack hover triggers pneumatic sputter cue")

	var p_brake := _spawn_player(0, Vector2(380.0, 387.0))
	for _i in 4:
		await physics_frame
	p_brake.velocity.x = 290.0
	Input.action_press("brake")
	await physics_frame
	await physics_frame
	Input.action_release("brake")
	_check(float(p_brake._chirp_cd) > 0.0, "High-speed floor braking triggers tire chirp cue")
	_world.free()
	_world = null


func _test_scorecard_assists_and_reset() -> void:
	_data.reset_run(0, false, false)
	var hud_script := load("res://scripts/ui/hud.gd")
	var hud: CanvasLayer = hud_script.new()
	var ranks_ok: bool = (
		str(hud.compute_act_rank(55.0, 2, 1, 1, 0)) == "S"
		and str(hud.compute_act_rank(90.0, 1, 0, 0, 1)) == "A"
		and str(hud.compute_act_rank(140.0, 1, 0, 0, 0)) == "B"
		and str(hud.compute_act_rank(140.0, 0, 0, 0, 0)) == "C"
	)
	root.add_child(hud)
	await process_frame
	_data.act_elapsed = 42.0
	_data.act_parries = 2
	_data.act_close_calls = 1
	_data.act_sockets = 1
	hud.open_shop()
	await process_frame
	var receipt := str(hud._shop_receipt_lbl.text)
	var focused := root.gui_get_focus_owner()
	_check(
		ranks_ok and receipt.contains("RANK S") and receipt.contains("SOCKETS 1") and focused == hud.get_shop_next_button(),
		"Scrap Shop receipt displays Rank S scorecard while preserving ShopNextBtn focus"
	)
	hud.free()

	_build_floor_world(true)
	_data.health = _data.max_health
	_data.p2_health = 45
	var p1 := _spawn_player(0, Vector2(300.0, 380.0))
	var p2 := _spawn_player(1, Vector2(540.0, 380.0))
	p1.teammate = p2
	p2.teammate = p1
	var med := Area2D.new()
	med.set_script(load("res://scripts/entities/pickup.gd"))
	med.set("kind", "health")
	med.set("ground_y", 420.0)
	med.set("velocity", Vector2.ZERO)
	med.global_position = p1.global_position
	_world.add_child(med)
	for _i in 4:
		await physics_frame
	_check(int(_data.act_team_assists) >= 1 and int(_data.p2_health) == 75, "Co-op Team Heal increments act_team_assists and heals partner")
	_juice.reset()
	_world.free()
	_world = null

	var before: Dictionary = _data.snapshot_persisted_campaign_state()
	_data.act_elapsed = 55.0
	_data.act_parries = 4
	_data.act_close_calls = 2
	_data.act_sockets = 1
	_data.act_team_assists = 1
	_data.reset_act_metrics()
	_check(
		float(_data.act_elapsed) == 0.0
		and int(_data.act_parries) == 0
		and int(_data.act_close_calls) == 0
		and int(_data.act_sockets) == 0
		and int(_data.act_team_assists) == 0
		and _data.snapshot_persisted_campaign_state() == before,
		"reset_act_metrics clears per-act telemetry without touching persisted campaign save"
	)


func _run() -> void:
	_data = root.get_node("GameData")
	_audio = root.get_node("AudioEngine")
	_juice = root.get_node("Juice")
	if _data.is_player_save() or FileAccess.file_exists(_data.save_path):
		printerr("[TENX] Supply a scratch --save-path")
		quit(2)
		return
	await _test_crown_power_sockets()
	await _test_act1_socket_reward()
	await _test_foley_and_wheelchair_feedback()
	await _test_scorecard_assists_and_reset()
	if not _failed:
		print("[TENX] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
