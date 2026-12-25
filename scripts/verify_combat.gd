extends SceneTree

## Verify King Bananalator telegraphs/failsafes, mid-boss salvo warning, HUD cues,
## B-button pause ownership defense-in-depth, co-op Team Heal sharing, and terminal safety (0.12.0).

const PAD_P1 := 4
const PAD_WRONG := 9

var _data: Node
var _seat: Node
var _juice: Node
var _world: Node2D
var _failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("[COMBAT] Timed out")
		quit(2)
	)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("[COMBAT] ", "PASS " if ok else "FAIL ", label)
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


func _tap_pad_b(device_id: int) -> void:
	for pressed in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.device = device_id
		ev.button_index = JOY_BUTTON_B
		ev.pressed = pressed
		ev.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func _test_boss_telegraphs_and_failsafes() -> void:
	_build_floor_world(false)
	var boss := CharacterBody2D.new()
	boss.set_script(load("res://scripts/entities/boss_bananalator.gd"))
	boss.global_position = Vector2(640.0, 316.5)
	_world.add_child(boss)

	var p := _spawn_player(0, Vector2(640.0, 380.0))
	await physics_frame
	await physics_frame
	_check(absf(p.velocity.x) >= 200.0, "King overlap contact pushes player cleanly horizontally")
	_juice.reset()

	boss._state = "leap"
	boss._state_timer = 0.02
	boss.global_position = Vector2(640.0, 316.5)
	boss.velocity = Vector2.ZERO
	for _i in 6:
		await physics_frame
	_check(boss._state == "stalk", "King leap state recovers cleanly to stalk once timer expires on floor")

	var hits0: int = int(boss.counter_hits)
	boss._state = "stalk"
	boss.take_damage(30.0, Vector2.RIGHT, "banana_parry")
	_check(
		boss._state == "recoil" and int(boss.counter_hits) == hits0 + 1 and float(boss.hp) <= float(boss.MAX_HP) - 55.0,
		"Banana parry interrupts King into recoil stagger with +25 crown counter damage"
	)
	_juice.reset()

	var mb := CharacterBody2D.new()
	mb.set_script(load("res://scripts/entities/mini_boss.gd"))
	mb.set("boss_id", "vine_mech")
	mb.set("stage_width", 2240.0)
	mb.set("ground_y", 420.0)
	mb.global_position = Vector2(820.0, 340.0)
	_world.add_child(mb)
	await physics_frame
	mb._attack_timer = 0.25
	mb.queue_redraw()
	await process_frame
	_check(float(mb._attack_timer) <= float(mb.SALVO_WARNING), "Mid-boss enters SALVO_WARNING telegraph window cleanly")

	_world.free()
	_world = null


func _test_hud_and_input_defense() -> void:
	_data.reset_run(0, false, false)
	_seat.assign_seat_device(0, PAD_P1, true)
	_seat.unassign_seat(1)

	var hud := CanvasLayer.new()
	hud.set_script(load("res://scripts/ui/hud.gd"))
	root.add_child(hud)
	await process_frame

	hud.update_boss_bar(500.0, 950.0, 2)
	var king_notches: bool = bool(hud._boss_notches.visible)
	hud.update_named_boss_bar("VINE-STALKER MECHA-CHIMP", 200.0, 340.0)
	var mid_notches: bool = bool(hud._boss_notches.visible)
	_check(king_notches and not mid_notches, "HUD shows King Bananalator phase threshold notches only for the King bar")

	var prev_sfx := float(_data.sfx_volume)
	var prev_mus := float(_data.music_volume)
	_data.sfx_volume = 0.0
	_data.music_volume = 0.0
	_data.settings_changed.emit()
	await process_frame
	var muted_vis: bool = bool(hud._mute_badge.visible)
	var remake_copy := str(hud.call("get_remake_badge_text"))
	_data.sfx_volume = prev_sfx
	_data.music_volume = prev_mus
	_data.settings_changed.emit()
	await process_frame
	var unmuted_vis: bool = bool(hud._mute_badge.visible)
	_check(
		muted_vis and not unmuted_vis and remake_copy == "2026+ MODERN REMAKE",
		"HUD toggles AUDIO MUTED badge while preserving RemakeModeBadge label"
	)

	_data.health = 25
	_data.stats_changed.emit()
	await process_frame
	var low_lbl := str(hud._hp_lbl.text)
	_data.health = 80
	_data.stats_changed.emit()
	await process_frame
	var normal_lbl := str(hud._hp_lbl.text)
	_check(
		low_lbl.ends_with(" !") and not normal_lbl.ends_with(" !"),
		"HUD flags critical HP <= 25%% and clears flag when healed (%s -> %s)" % [low_lbl, normal_lbl]
	)

	var resumed := [0]
	hud.resume_pressed.connect(func() -> void: resumed[0] += 1)
	hud.set_paused_ui(true, "PAUSED BY P1 (PAD #4)", "P1: PAD #4")
	_tap_pad_b(PAD_WRONG)
	await process_frame
	await process_frame
	var after_wrong: int = resumed[0]
	_tap_pad_b(PAD_P1)
	await process_frame
	await process_frame
	_check(
		after_wrong == 0 and resumed[0] == 1,
		"HUD Pause B-button ignores unassigned Pad #9 and resumes on assigned Pad #4"
	)
	hud.free()

	var toggled := [0]
	var actions: HBoxContainer = load("res://scripts/ui/arcade_actions.gd").new(
		300,
		func() -> void: toggled[0] += 1,
		func() -> void: pass,
		func() -> void: pass,
		func() -> void: pass
	)
	root.add_child(actions)
	await process_frame
	_tap_pad_b(PAD_P1)
	await process_frame
	var hidden_hits: int = toggled[0]
	actions.update_choices(true, false)
	_tap_pad_b(PAD_WRONG)
	await process_frame
	var wrong_hits: int = toggled[0]
	_tap_pad_b(PAD_P1)
	await process_frame
	_check(
		hidden_hits == 0 and wrong_hits == 0 and toggled[0] == 1,
		"ArcadeActions ignores B when hidden and blocks unassigned Pad #9 while open"
	)
	actions.free()


func _test_coop_team_heal_and_terminal_safety() -> void:
	_build_floor_world(true)
	_data.health = _data.max_health
	_data.p2_health = 50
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
	_check(
		_data.health == _data.max_health and _data.p2_health == 80,
		"Full-HP P1 collecting medkit heals injured co-op partner (+30 -> P2=%d)" % _data.p2_health
	)
	_juice.reset()

	var term := Area2D.new()
	term.set_script(load("res://scripts/entities/destructible_prop.gd"))
	term.set("prop_kind", "terminal")
	term.set("lore_id", "lore_jungle")
	term.global_position = Vector2(720.0, 380.0)
	var activated_id := [""]
	term.lore_activated.connect(func(lid: String) -> void: activated_id[0] = lid)
	_world.add_child(term)
	await physics_frame

	p1.is_downed = true
	p1.global_position = Vector2(720.0, 380.0)
	for _i in 4:
		await physics_frame
	var blocked_downed: bool = is_instance_valid(term) and not bool(term._destroyed) and activated_id[0] == ""

	p1.is_downed = false
	p1.global_position = Vector2(660.0, 380.0)
	await physics_frame
	await physics_frame
	p1.global_position = Vector2(720.0, 380.0)
	for _i in 4:
		await physics_frame
	_check(
		blocked_downed and activated_id[0] == "lore_jungle" and not is_instance_valid(term),
		"Lore terminal ignores downed rider and activates cleanly for standing rider"
	)
	_juice.reset()
	_world.free()
	_world = null


func _test_wave1_regressions() -> void:
	_build_floor_world(false)
	var p := _spawn_player(0, Vector2(500.0, 380.0))
	var ape := CharacterBody2D.new()
	ape.set_script(load("res://scripts/entities/enemy_monkey.gd"))
	ape.set("kind", "runner")
	ape.global_position = p.global_position
	_world.add_child(ape)
	await physics_frame
	p.global_position = ape.global_position
	ape.hp = 100.0
	ape.max_hp = 100.0
	ape.velocity = Vector2.ZERO
	p.facing = -1.0
	p.is_slamming = true
	p.call("_on_landed")
	_check(
		ape.velocity.is_finite() and absf(ape.velocity.x) > 100.0 and ape.velocity.x < 0.0,
		"Orbital Wheel-Slam at zero offset applies finite non-zero facing knockback (vx=%.1f)" % ape.velocity.x
	)

	_data.lives = 2
	_data.health = 10
	p.set("_invuln_timer", 0.0)
	p.velocity = Vector2(320.0, 480.0)
	p.set("_jump_buffer", 0.1)
	p.set("_dash_buffer", 0.1)
	p.set("_p2_jump_prev", true)
	p.set("_p2_dash_prev", true)
	p.take_damage(50, Vector2(200.0, -200.0))
	_check(
		_data.lives == 1
		and p.velocity == Vector2.ZERO
		and float(p.get("_jump_buffer")) == 0.0
		and float(p.get("_dash_buffer")) == 0.0
		and not bool(p.get("_p2_jump_prev"))
		and not bool(p.get("_p2_dash_prev")),
		"Extra Life respawn zeroes velocity and stale jump/dash buffers"
	)
	_juice.reset()
	_world.free()
	_world = null

	var ban_idx := -1
	for st in _data.STAGES:
		if bool(st.get("has_bananalator", false)) and str(st.get("mid_boss", "")) != "":
			ban_idx = int(st["index"])
			break
	if ban_idx >= 0:
		_data.reset_run(ban_idx, false, false)
		var stage_scene: Node = load("res://scripts/modes/deluxe_game.gd").new()
		root.add_child(stage_scene)
		await process_frame
		if stage_scene._cutscene and stage_scene._cutscene.is_active():
			stage_scene._cutscene._finish()
		stage_scene._spawn_mid_boss(str(_data.STAGES[ban_idx]["mid_boss"]))
		await process_frame
		var reversed_mult: float = float(stage_scene._conveyor_dir_mult)
		var mb: Node = stage_scene._mid_boss
		if is_instance_valid(mb):
			mb.mid_boss_defeated.emit(mb.global_position)
		await process_frame
		var restored_mult: float = float(stage_scene._conveyor_dir_mult)
		_check(
			is_equal_approx(reversed_mult, -1.35) and is_equal_approx(restored_mult, 1.0),
			"Act %d Bananalator mid-boss defeat restores conveyor direction (%.2f -> %.2f)" % [ban_idx + 1, reversed_mult, restored_mult]
		)
		stage_scene.free()
		_juice.reset()
	else:
		_check(false, "Found Bananalator stage with mid-boss")


func _test_v0190_zero_vectors_and_security() -> void:
	_build_floor_world(false)
	var p := _spawn_player(0, Vector2(500.0, 380.0))
	var boss := CharacterBody2D.new()
	boss.set_script(load("res://scripts/entities/boss_bananalator.gd"))
	boss.global_position = p.global_position
	_world.add_child(boss)
	await physics_frame
	p.global_position = boss.global_position
	var b_before := get_nodes_in_group("enemy_bananas").size()
	boss.call("_fire_banana_fan", 3)
	var bananas := get_nodes_in_group("enemy_bananas")
	var king_ok := bananas.size() >= b_before + 3
	for bn in bananas:
		var bv: Vector2 = bn.get("velocity")
		if not bv.is_finite() or absf(bv.x) < 1.0:
			king_ok = false
	_check(king_ok, "King Bananalator fan at exact zero offset spawns finite non-zero horizontal bananas")
	boss.queue_free()

	var mb := CharacterBody2D.new()
	mb.set_script(load("res://scripts/entities/mini_boss.gd"))
	mb.set("boss_id", "vine_mech")
	mb.global_position = Vector2(720.0, 340.0)
	_world.add_child(mb)
	await physics_frame
	var mb_before := get_nodes_in_group("enemy_bananas").size()
	mb.call("_fire_salvo", mb.global_position)
	var mb_bananas := get_nodes_in_group("enemy_bananas")
	var mb_ok := mb_bananas.size() >= mb_before + 1
	for bn in mb_bananas:
		var bv2: Vector2 = bn.get("velocity")
		if not bv2.is_finite() or absf(bv2.x) < 1.0:
			mb_ok = false
	_check(mb_ok, "Mid-boss salvo at exact zero offset spawns finite non-zero horizontal bananas")

	var zb := Area2D.new()
	zb.set_script(load("res://scripts/entities/banana_projectile.gd"))
	zb.global_position = Vector2(400.0, 320.0)
	zb.set("velocity", Vector2.ZERO)
	zb.set("fall_gravity", 0.0)
	_world.add_child(zb)
	await physics_frame
	zb.call("deflect_by_player", Vector2.ZERO)
	var zvel: Vector2 = zb.get("velocity")
	_check(zvel.is_finite() and zvel.length() > 600.0, "Banana parry with Vector2.ZERO produces finite non-zero velocity")

	_data.owned_upgrades["explosive_brains"] = true
	var a1 := CharacterBody2D.new()
	a1.set_script(load("res://scripts/entities/enemy_monkey.gd"))
	a1.set("kind", "runner")
	a1.global_position = Vector2(620.0, 380.0)
	_world.add_child(a1)
	var a2 := CharacterBody2D.new()
	a2.set_script(load("res://scripts/entities/enemy_monkey.gd"))
	a2.set("kind", "runner")
	a2.global_position = Vector2(620.0, 380.0)
	_world.add_child(a2)
	await physics_frame
	a1.global_position = a2.global_position
	a1.facing_right = false
	a2.hp = 100.0
	a2.max_hp = 100.0
	a2.velocity = Vector2.ZERO
	a1.call("_die", 0.0)
	_check(
		a2.velocity.is_finite() and absf(a2.velocity.x) > 100.0,
		"Explosive brains death at exact zero offset applies finite non-zero knockback (vx=%.1f)" % a2.velocity.x
	)
	_data.owned_upgrades.erase("explosive_brains")
	await process_frame
	_juice.reset()
	_world.free()
	_world = null


func _run() -> void:
	_data = root.get_node("GameData")
	_seat = root.get_node("SeatInput")
	_juice = root.get_node("Juice")
	if _data.is_player_save() or FileAccess.file_exists(_data.save_path):
		printerr("[COMBAT] Supply a scratch --save-path")
		quit(2)
		return
	await _test_boss_telegraphs_and_failsafes()
	await _test_hud_and_input_defense()
	await _test_coop_team_heal_and_terminal_safety()
	await _test_wave1_regressions()
	await _test_v0190_zero_vectors_and_security()
	_seat.unassign_seat(0)
	_seat.unassign_seat(1)
	_seat.clear_all_states()
	if not _failed:
		print("[COMBAT] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
