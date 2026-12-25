extends Node2D

## 2026+ Deluxe Campaign Controller — Planet Simia-9 (All 6 Acts + Endless Mode!)
## Builds each stage dynamically around the authentic July 2000 backgrounds,
## platforms, conveyor belts, Bananalator 336 power cores, weapon unlock crates,
## "DOG POOP MAKES ME CRY" Easter egg sign, Orbital Banana Elevator, and the Final Act (Act 6) KING BANANALATOR Boss!

signal return_to_menu
signal road_requested

var _stage: Dictionary
var _world_draw: Node2D
var _player: CharacterBody2D
var _player2: CharacterBody2D = null
var _camera: Camera2D
var _hud: CanvasLayer
var _cutscene: CanvasLayer
var _act1_encounter: Node2D = null

var _spawn_timer: float = 0.8
var _stage_cleared: bool = false
var _cores_remaining: int = 0
var _mid_boss_spawned: bool = false
var _mid_boss_alive: bool = false
var _mid_boss: Node = null
var _boss_spawned: bool = false
var _exit_x: float = 2000.0
var _bg_tex: Texture2D
var _conveyors: Array = []
var _conveyor_dir_mult: float = 1.0
var _socket_surge_timer: float = 0.0
var _platforms: Array = []
var _conveyor_anim: float = 0.0
var _paused: bool = false
var _was_paused_before_disconnect: bool = false
var _game_over: bool = false
var _suppress_cutscenes: bool = false
var _pending_stage_intro: bool = false
var _stage_rng: RandomNumberGenerator
var locked_gate_blocks: int = 0
var _locked_gate_feedback_cd: float = 0.0
var _was_touching_locked_gate: bool = false
var _forest_parcel_pos: Vector2 = Vector2.ZERO
var _forest_parcel_active: bool = false
var _forest_parcel_cd: float = 4.0
var _tram_x: float = -180.0
var _tram_dropped: bool = false
var _elevator_floor: int = 1
var _boss_ref: Node = null
var _cam_look_x: float = 95.0
var endless_wave: int = 1
var endless_wave_kills: int = 0
var endless_wave_goal: int = 10
var endless_breather: float = 0.0
var endless_overclock: bool = false
var endless_overclock_armed: bool = false

var _player_script := preload("res://scripts/entities/player.gd")
var _enemy_script := preload("res://scripts/entities/enemy_monkey.gd")
var _mini_boss_script := preload("res://scripts/entities/mini_boss.gd")
var _boss_script := preload("res://scripts/entities/boss_bananalator.gd")
var _pickup_script := preload("res://scripts/entities/pickup.gd")
var _prop_script := preload("res://scripts/entities/destructible_prop.gd")
var _hud_script := preload("res://scripts/ui/hud.gd")
var _cutscene_script := preload("res://scripts/ui/cutscene_overlay.gd")
var _act1_encounter_script := preload("res://scripts/modes/act1_encounter.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_suppress_cutscenes = ("--smoke-test" in OS.get_cmdline_user_args()) or ("--capture-screenshots" in OS.get_cmdline_user_args())
	_hud = CanvasLayer.new()
	_hud.set_script(_hud_script)
	add_child(_hud)
	_hud.shop_continue_pressed.connect(_on_shop_continue)
	_hud.resume_pressed.connect(_on_resume_pressed)
	_hud.restart_pressed.connect(_restart_stage)
	_hud.menu_pressed.connect(_go_menu)
	_hud.pause_toggle_requested.connect(_on_keyboard_pause_pressed)
	_hud.disconnect_continue_keyboard_pressed.connect(_on_disconnect_continue_keyboard)

	_cutscene = CanvasLayer.new()
	_cutscene.set_script(_cutscene_script)
	add_child(_cutscene)
	_cutscene.cutscene_finished.connect(_on_cutscene_finished)

	SeatInput.register_gameplay_owner(self)
	SeatInput.seat_pause_pressed.connect(_on_seat_pause_pressed)
	SeatInput.seat_weapon_cycled.connect(_on_seat_weapon_cycled)
	SeatInput.seat_controller_disconnected.connect(_on_seat_controller_disconnected)
	SeatInput.seat_controller_reassigned.connect(_on_seat_controller_reassigned)
	SeatInput.reassign_wrong_seat_attempt.connect(_on_reassign_wrong_seat_attempt)
	SeatInput.seat_assignment_changed.connect(_on_seat_assignment_changed)

	_load_stage(GameData.stage_index)


func _exit_tree() -> void:
	if SeatInput.seat_pause_pressed.is_connected(_on_seat_pause_pressed):
		SeatInput.seat_pause_pressed.disconnect(_on_seat_pause_pressed)
	if SeatInput.seat_weapon_cycled.is_connected(_on_seat_weapon_cycled):
		SeatInput.seat_weapon_cycled.disconnect(_on_seat_weapon_cycled)
	if SeatInput.seat_controller_disconnected.is_connected(_on_seat_controller_disconnected):
		SeatInput.seat_controller_disconnected.disconnect(_on_seat_controller_disconnected)
	if SeatInput.seat_controller_reassigned.is_connected(_on_seat_controller_reassigned):
		SeatInput.seat_controller_reassigned.disconnect(_on_seat_controller_reassigned)
	if SeatInput.reassign_wrong_seat_attempt.is_connected(_on_reassign_wrong_seat_attempt):
		SeatInput.reassign_wrong_seat_attempt.disconnect(_on_reassign_wrong_seat_attempt)
	if SeatInput.seat_assignment_changed.is_connected(_on_seat_assignment_changed):
		SeatInput.seat_assignment_changed.disconnect(_on_seat_assignment_changed)
	SeatInput.unregister_gameplay_owner(self)


func _is_modal_blocked() -> bool:
	return _game_over or (_cutscene != null and _cutscene.is_active()) or (_hud != null and (_hud.is_shop_open() or _hud.is_gameover_or_victory_open()))


func _can_toggle_pause() -> bool:
	if _is_modal_blocked():
		return false
	if SeatInput.reassign_mode or (_hud != null and _hud.is_disconnect_open()):
		return false
	return true


func _sync_input_context() -> void:
	SeatInput.pause_overlay_active = _paused
	SeatInput.modal_overlay_active = _is_modal_blocked()


func _set_paused(paused: bool, actor_seat: int, actor_device: int) -> void:
	_paused = paused
	get_tree().paused = _paused
	SeatInput.clear_all_states()
	if _paused:
		SeatInput.set_pause_actor(actor_seat, actor_device)
		_hud.set_paused_ui(true, SeatInput.get_pause_actor_label(), SeatInput.get_ownership_summary())
	else:
		_hud.set_paused_ui(false)
	_sync_input_context()


func _on_seat_pause_pressed(seat: int) -> void:
	if not _can_toggle_pause():
		return
	_set_paused(not _paused, seat, SeatInput.get_seat_device(seat))


func _on_keyboard_pause_pressed() -> void:
	if not _can_toggle_pause():
		return
	_set_paused(not _paused, -1, -1)


func _on_resume_pressed() -> void:
	if _paused:
		_set_paused(false, -1, -1)


func _on_seat_weapon_cycled(_seat: int, dir: int) -> void:
	if _paused or _is_modal_blocked() or SeatInput.reassign_mode or get_tree().paused:
		return
	GameData.cycle_weapon(dir)


func _on_seat_controller_disconnected(seat: int, device_id: int) -> void:
	_was_paused_before_disconnect = _paused
	_paused = false
	_hud.set_paused_ui(false)
	get_tree().paused = true
	_hud.show_disconnect_prompt(seat, device_id, SeatInput.get_ownership_summary())
	_sync_input_context()


func _on_reassign_wrong_seat_attempt(_target_seat: int, owner_seat: int, device_id: int) -> void:
	_hud.set_disconnect_feedback("PAD #%d IS ASSIGNED TO P%d — PRESS A BUTTON ON ANOTHER CONTROLLER OR USE KEYBOARD" % [device_id, owner_seat + 1])


func _on_seat_controller_reassigned(seat: int, new_device_id: int) -> void:
	_hud.hide_disconnect_prompt()
	if _was_paused_before_disconnect:
		_was_paused_before_disconnect = false
		_set_paused(true, seat, new_device_id)
	else:
		_paused = false
		get_tree().paused = false
		_sync_input_context()


func _on_disconnect_continue_keyboard() -> void:
	SeatInput.resolve_disconnect_continue_keyboard()
	_hud.hide_disconnect_prompt()
	if _was_paused_before_disconnect:
		_was_paused_before_disconnect = false
		_set_paused(true, -1, -1)
	else:
		_paused = false
		get_tree().paused = false
		_sync_input_context()


func _on_seat_assignment_changed(_seat: int, _device_id: int) -> void:
	if _paused and _hud != null:
		_hud.refresh_pause_seat_status(SeatInput.get_ownership_summary())


func _on_cutscene_finished() -> void:
	SeatInput.clear_all_states()
	_sync_input_context()
	if _pending_stage_intro:
		_pending_stage_intro = false
		_hud.show_stage_intro(_stage)


func _restart_stage() -> void:
	get_tree().paused = false
	_paused = false
	_was_paused_before_disconnect = false
	_game_over = false
	SeatInput.cancel_disconnect_prompt()
	_hud.hide_disconnect_prompt()
	if GameData.lives <= 0 or GameData.practice_mode:
		GameData.reset_run(GameData.stage_index, GameData.endless_mode, GameData.coop_mode)
	_load_stage(GameData.stage_index)


func _go_menu() -> void:
	get_tree().paused = false
	_paused = false
	_was_paused_before_disconnect = false
	SeatInput.cancel_disconnect_prompt()
	return_to_menu.emit()


func _on_shop_continue() -> void:
	get_tree().paused = false
	if GameData.stage_index == 1 and not GameData.endless_mode and not GameData.practice_mode:
		GameData.save_campaign_checkpoint(true)
		road_requested.emit()
		return
	GameData.stage_index += 1
	if GameData.stage_index >= GameData.STAGES.size():
		GameData.stage_index = 0
	_load_stage(GameData.stage_index)


func _load_stage(idx: int) -> void:
	# Clean previous stage world children (keep _hud and _cutscene)
	for c in get_children():
		if c != _hud and c != _cutscene:
			c.queue_free()
	_player2 = null
	_act1_encounter = null

	_stage = GameData.STAGES[clampi(idx, 0, GameData.STAGES.size() - 1)]
	_stage_rng = GameData.make_rng(idx * 7919 + 101)
	_bg_tex = load(_stage["bg"])
	_platforms = _stage["platforms"]
	_conveyors = _stage["conveyors"]
	_conveyor_dir_mult = 1.0
	_socket_surge_timer = 0.0
	GameData.reset_act_metrics()
	_stage_cleared = false
	_mid_boss_spawned = false
	_mid_boss_alive = false
	_mid_boss = null
	_boss_spawned = false
	_boss_ref = null
	_forest_parcel_active = false
	_forest_parcel_cd = 2.0
	_forest_parcel_pos = Vector2(clampf(_stage_rng.randf_range(420.0, 2400.0), 420.0, float(_stage["width"]) - 420.0), 68.0)
	_tram_x = -180.0
	_tram_dropped = false
	_elevator_floor = 1
	_cores_remaining = 0
	_cam_look_x = 95.0
	endless_wave = 1
	endless_wave_kills = 0
	endless_wave_goal = 10
	endless_breather = 0.0
	endless_overclock = false
	endless_overclock_armed = false
	if GameData.endless_mode:
		GameData.endless_wave = 1
		GameData.endless_overclock_waves = 0
	locked_gate_blocks = 0
	_locked_gate_feedback_cd = 0.0
	_was_touching_locked_gate = false
	GameData.stage_kills = 0
	_exit_x = float(_stage["width"]) - 160.0
	_spawn_timer = 1.0

	_paused = false
	_was_paused_before_disconnect = false
	_pending_stage_intro = false
	get_tree().paused = false
	AudioEngine.play_music(_stage["music"])
	_hud.update_boss_bar(0.0, 1.0, 1)
	_hud.set_paused_ui(false)
	_hud.hide_disconnect_prompt()

	if not GameData.endless_mode:
		GameData.save_campaign_checkpoint()

	# Play MS-Paint-Punk Comic Cutscenes on key story acts (defer stage intro card until cutscene finishes!)
	var plays_cutscene := (
		not GameData.practice_mode and not _suppress_cutscenes
		and not GameData.endless_mode and (idx == 0 or idx == 3)
	)
	if plays_cutscene:
		_pending_stage_intro = true
		_hud.hide_stage_intro()
		if idx == 0:
			_cutscene.play_cutscene("intro_crash")
		elif idx == 3:
			_cutscene.play_cutscene("pre_banana_plant")
	elif GameData.endless_mode:
		_hud.hide_stage_intro()
	else:
		_hud.show_stage_intro(_stage)
	SeatInput.clear_all_states()
	_sync_input_context()

	# Background + Platforms + Conveyor renderer node
	_world_draw = Node2D.new()
	_world_draw.z_index = -10
	add_child(_world_draw)
	_world_draw.draw.connect(_draw_world)

	# Build solid floor, walls, and one-way jumpable platforms!
	_build_world_colliders()

	# Spawn Frodo (P1)!
	_player = CharacterBody2D.new()
	_player.set_script(_player_script)
	_player.set("player_id", 0)
	_player.global_position = Vector2(120.0, float(_stage["ground_y"]) - 40.0)
	_player.set("gravity_scale", float(_stage["gravity_scale"]))
	_player.set("stage_width", float(_stage["width"]))
	_player.player_died.connect(_on_player_died)
	add_child(_player)

	# Spawn TURBO-CHAIR P2 in Local 2-Player Couch Co-Op mode!
	if GameData.coop_mode:
		_player2 = CharacterBody2D.new()
		_player2.set_script(_player_script)
		_player2.set("player_id", 1)
		_player2.global_position = Vector2(185.0, float(_stage["ground_y"]) - 40.0)
		_player2.set("gravity_scale", float(_stage["gravity_scale"]))
		_player2.set("stage_width", float(_stage["width"]))
		_player2.player_died.connect(_on_player_died)
		add_child(_player2)
		_player.teammate = _player2
		_player2.teammate = _player

	# Camera tracking Frodo smoothly across the 2240/3200/1280px worlds
	_camera = Camera2D.new()
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(_stage["width"])
	_camera.limit_bottom = 540
	_camera.position_smoothing_enabled = not GameData.coop_mode
	_camera.position_smoothing_speed = 8.0
	add_child(_camera)
	_camera.make_current()

	# Spawn stage weapon unlock crate (Shotgun Act 2, Minigun Act 3, Lasergun Act 4)
	var unlock_w: String = _stage["unlock_weapon"]
	if unlock_w != "" and not GameData.weapons[unlock_w]["have"]:
		var crate := Area2D.new()
		crate.set_script(_pickup_script)
		crate.global_position = Vector2(360.0, float(_stage["ground_y"]) - 40.0)
		crate.set("kind", "weapon")
		crate.set("weapon_id", unlock_w)
		crate.set("ground_y", float(_stage["ground_y"]))
		add_child(crate)

	# Act 1 Recoverable Normal Encounter: Crash-Site Plasma Vent & Banana-Shock Barrier (x = 280..860)
	if idx == 0 and not GameData.endless_mode:
		_act1_encounter = Node2D.new()
		_act1_encounter.set_script(_act1_encounter_script)
		_act1_encounter.set("ground_y", float(_stage["ground_y"]))
		_act1_encounter.set("gravity_scale", float(_stage["gravity_scale"]))
		add_child(_act1_encounter)

	# Spawn explosive banana barrels scattered across the stage
	var stage_w := float(_stage["width"])
	var gx := float(_stage["ground_y"])
	var barrel_x := 900.0 if idx == 0 else 560.0
	while barrel_x < stage_w - 300.0:
		var barrel := Area2D.new()
		barrel.set_script(_prop_script)
		barrel.global_position = Vector2(barrel_x, gx - 22.0)
		barrel.set("prop_kind", "barrel")
		add_child(barrel)
		barrel_x += _stage_rng.randf_range(520.0, 740.0)

	# Act 4 special setpieces: "DOG POOP MAKES ME CRY" sign + 3 Bananalator 336 Power Cores!
	if _stage["has_sign"]:
		var sign_prop := Area2D.new()
		sign_prop.set_script(_prop_script)
		sign_prop.global_position = Vector2(230.0, gx - 46.0)
		sign_prop.set("prop_kind", "sign")
		add_child(sign_prop)

	if _stage["has_bananalator"] and not GameData.endless_mode:
		_cores_remaining = 3
		for core_pos in [Vector2(1140, 260), Vector2(1300, 388), Vector2(1460, 260)]:
			var core := Area2D.new()
			core.set_script(_prop_script)
			core.global_position = core_pos
			core.set("prop_kind", "core")
			core.prop_destroyed.connect(_on_prop_destroyed)
			add_child(core)

	# Hidden Simia-9 Lore Terminal perched on an upper platform!
	var lid: String = str(_stage.get("lore_id", ""))
	if lid != "" and _platforms.size() >= 2 and not GameData.endless_mode:
		var plat: Rect2 = _platforms[1]
		var term := Area2D.new()
		term.set_script(_prop_script)
		term.global_position = Vector2(plat.position.x + plat.size.x * 0.5, plat.position.y - 24.0)
		term.set("prop_kind", "terminal")
		term.set("lore_id", lid)
		term.lore_activated.connect(_on_lore_activated)
		add_child(term)

	# Overhead Crown Power Socket: redirect a banana or fire the 999-Volt Rail into it!
	if not _stage["is_boss"]:
		var sock := Area2D.new()
		sock.set_script(_prop_script)
		sock.global_position = Vector2(1240.0, gx - 165.0) if idx == 0 else Vector2(clampf(stage_w * 0.48, 720.0, stage_w - 420.0), gx - 175.0)
		sock.set("prop_kind", "socket")
		sock.socket_powered.connect(_on_socket_powered)
		add_child(sock)

	# Act 6 Final Boss: KING BANANALATOR!
	if _stage["is_boss"]:
		_spawn_boss()

	_update_objective_text()


func _build_world_colliders() -> void:
	var stage_w := float(_stage["width"])
	var gx := float(_stage["ground_y"])

	var world_body := StaticBody2D.new()
	world_body.collision_layer = 1
	world_body.collision_mask = 0
	add_child(world_body)

	# Main ground collider
	var floor_col := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(stage_w + 200.0, 140.0)
	floor_col.shape = floor_rect
	floor_col.position = Vector2(stage_w * 0.5, gx + 70.0)
	world_body.add_child(floor_col)

	# Left & Right stage boundary walls
	for wx in [-20.0, stage_w + 20.0]:
		var wall := CollisionShape2D.new()
		var wrect := RectangleShape2D.new()
		wrect.size = Vector2(40.0, 600.0)
		wall.shape = wrect
		wall.position = Vector2(wx, 270.0)
		world_body.add_child(wall)

	# Jumpable one-way platforms (so Frodo can jetpack right up through them!)
	for p in _platforms:
		var r: Rect2 = p
		var plat_body := StaticBody2D.new()
		plat_body.collision_layer = 1
		plat_body.collision_mask = 0
		var pcol := CollisionShape2D.new()
		var prect := RectangleShape2D.new()
		prect.size = r.size
		pcol.shape = prect
		pcol.position = r.position + r.size * 0.5
		pcol.one_way_collision = true
		plat_body.add_child(pcol)
		add_child(plat_body)


func _process(delta: float) -> void:
	if _game_over or _player == null or not is_instance_valid(_player):
		return

	_conveyor_anim += delta
	_socket_surge_timer = maxf(0.0, _socket_surge_timer - delta)
	GameData.act_elapsed += delta
	_step_stage_setpieces(delta)
	_world_draw.queue_redraw()
	queue_redraw() # Updates neon aim crosshair

	# Smooth camera with look-ahead + Dynamic Co-Op midpoint & zoom + trauma shake!
	if GameData.coop_mode and _player2 != null and is_instance_valid(_player2):
		var mid_x := (_player.global_position.x + _player2.global_position.x) * 0.5
		var sep := absf(_player.global_position.x - _player2.global_position.x)
		var target_zoom := clampf(1.0 - maxf(0.0, sep - 420.0) / 1400.0, 0.78, 1.0)
		var zoom := lerpf(_camera.zoom.x, target_zoom, minf(1.0, delta * 4.5))
		_camera.zoom = Vector2.ONE * minf(zoom, 840.0 / maxf(1, sep))
		_hud.show_regroup(sep >= 940.0)
		_camera.global_position = Vector2(mid_x, 270.0) + Juice.get_shake_offset()
	else:
		_camera.zoom = Vector2.ONE
		_cam_look_x = lerpf(_cam_look_x, _player.facing * 95.0, minf(1.0, delta * 7.5))
		var target_cam := Vector2(_player.global_position.x, 270.0) + Vector2(_cam_look_x, 0.0)
		_camera.global_position = target_cam + Juice.get_shake_offset()

	# Update HUD jetpack fuel gauge
	_hud.set_jet_fuel(_player.jet_fuel, _player.max_jet_fuel)
	if is_instance_valid(_player2):
		_hud.set_partner_fuel(_player2.jet_fuel, _player2.max_jet_fuel)

	# Conveyor belt push in Act 4 & 5 for ALL active players!
	var belt_mult := _effective_conveyor_mult()
	for p_node in get_tree().get_nodes_in_group("player"):
		if p_node is CharacterBody2D and p_node.is_on_floor():
			for c in _conveyors:
				var r: Rect2 = c["rect"]
				if p_node.global_position.x >= r.position.x and p_node.global_position.x <= r.position.x + r.size.x:
					if absf(p_node.global_position.y - r.position.y) < 55.0:
						p_node.conveyor_push = float(c["speed"]) * belt_mult

	# Enemy spawning (scaled up in 2P Co-Op and Endless Overclock waves!)
	if GameData.endless_mode and endless_breather > 0.0:
		endless_breather = maxf(0.0, endless_breather - delta)
		_update_objective_text()
		if endless_breather <= 0.0:
			_start_next_endless_wave()
	if not _stage_cleared and not _stage["is_boss"] and (not GameData.endless_mode or endless_breather <= 0.0):
		_spawn_timer -= delta
		var active_enemies := get_tree().get_nodes_in_group("enemies").size()
		var wave_extra := (mini(4, int((endless_wave - 1) / 2)) + (2 if endless_overclock else 0)) if GameData.endless_mode else 0
		var max_e := int(_stage["max_enemies"]) + (2 if GameData.endless_mode else 0) + (2 if GameData.coop_mode else 0) + wave_extra
		if _spawn_timer <= 0.0 and active_enemies < max_e:
			_spawn_enemy()
			_spawn_timer = maxf(0.45, float(_stage["spawn_rate"]) * (0.85 if GameData.endless_mode else 1.0) * (0.78 if (GameData.endless_mode and endless_overclock) else 1.0) * (0.82 if GameData.coop_mode else 1.0))

	# Check reaching stage Exit Gate / BOSS Door (visible both locked and unlocked!)
	_locked_gate_feedback_cd = maxf(0.0, _locked_gate_feedback_cd - delta)
	if not _stage["is_boss"] and not GameData.endless_mode:
		var any_touching_locked := false
		for p_node in get_tree().get_nodes_in_group("player"):
			if not (p_node is CharacterBody2D) or not is_instance_valid(p_node) or bool(p_node.get("is_downed")):
				continue
			var pb := p_node as CharacterBody2D
			if pb.global_position.x >= _exit_x - 50.0:
				if _stage_cleared:
					_complete_stage()
					return
				else:
					any_touching_locked = true
					# Physically block players from rolling past the locked gate door
					if pb.global_position.x > _exit_x - 16.0:
						pb.global_position.x = _exit_x - 16.0
						if pb.velocity.x > 0.0:
							pb.velocity.x = 0.0
					if not _was_touching_locked_gate or _locked_gate_feedback_cd <= 0.0:
						locked_gate_blocks += 1
						_locked_gate_feedback_cd = 1.15
						AudioEngine.play_synth("punch", 0.75, 0.9, -7.0)
						Juice.add_shake(0.12)
						Juice.spawn_floating_text(self, Vector2(_exit_x - 45.0, float(_stage["ground_y"]) - 155.0), "GATE LOCKED — FINISH ACT OBJECTIVE FIRST!", Color(1.0, 0.45, 0.2), 16)
		_was_touching_locked_gate = any_touching_locked


func _draw() -> void:
	# Draw crisp neon aiming reticle (follows mouse cursor OR right-stick / arrow aim!)
	if _player != null and is_instance_valid(_player) and not _paused and not _game_over and not SeatInput.reassign_mode:
		var mouse_aim: bool = bool(_player.get("_using_mouse_aim")) and not GameData.using_gamepad
		var mp: Vector2 = get_global_mouse_position() if mouse_aim else (_player.global_position + Vector2(0, -10) + (_player.get("aim_dir") as Vector2) * 120.0)
		var wcol: Color = GameData.WEAPONS[GameData.active_weapon]["color"]
		draw_arc(mp, 11.0, 0.0, TAU, 24, wcol, 2.0)
		draw_line(mp + Vector2(-16, 0), mp + Vector2(-6, 0), wcol, 2.0)
		draw_line(mp + Vector2(6, 0), mp + Vector2(16, 0), wcol, 2.0)
		draw_line(mp + Vector2(0, -16), mp + Vector2(0, -6), wcol, 2.0)
		draw_line(mp + Vector2(0, 6), mp + Vector2(0, 16), wcol, 2.0)
		draw_circle(mp, 2.2, Color.WHITE)
	if (
		GameData.coop_mode
		and not _paused
		and not _game_over
		and not SeatInput.reassign_mode
		and is_instance_valid(_player)
		and is_instance_valid(_player2)
		and _player.is_downed != _player2.is_downed
	):
		var rescuer: CharacterBody2D = _player2 if _player.is_downed else _player
		var downed: CharacterBody2D = _player if _player.is_downed else _player2
		var to_downed := downed.global_position - rescuer.global_position
		var dist := to_downed.length()
		if dist >= 90.0:
			var dir_n := to_downed / dist
			var pulse := 0.5 + 0.5 * sin(_conveyor_anim * 8.0)
			if dist >= 120.0:
				var seg := 22.0
				var gap := 14.0
				var t := 52.0
				while t < dist - 48.0:
					var p0 := rescuer.global_position + dir_n * t
					var p1 := rescuer.global_position + dir_n * minf(t + seg, dist - 48.0)
					var lcol := Color(0.0, 0.96, 1.0, 0.42 + 0.25 * pulse) if int(t / (seg + gap)) % 2 == 0 else Color(1.0, 0.35, 0.35, 0.52 + 0.25 * pulse)
					draw_line(p0, p1, lcol, 2.5)
					t += seg + gap
			var down_tag := "P1" if downed == _player else "P2"
			var call_txt := "REVIVE %s >>>" % down_tag if dir_n.x >= 0.0 else "<<< REVIVE %s" % down_tag
			var stage_w := float(_stage["width"])
			var anchor := rescuer.global_position + dir_n * 68.0 + Vector2(0.0, -44.0)
			anchor.x = clampf(anchor.x, 76.0, stage_w - 76.0)
			anchor.y = clampf(anchor.y, 70.0, 440.0)
			var box := Rect2(anchor - Vector2(62.0, 14.0), Vector2(124.0, 22.0))
			var accent := Color(0.25, 1.0, 0.4) if pulse > 0.5 else Color(1.0, 0.33, 0.33)
			draw_rect(box, Color("#10142be8"))
			draw_rect(box, accent, false, 2.0)
			draw_string(ThemeDB.fallback_font, box.position + Vector2(0.0, 16.0), call_txt, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 12, Color("#fff7dc"))


func _draw_world() -> void:
	var stage_w := float(_stage["width"])
	var accent: Color = _stage["accent"]

	# Draw the authentic July 2000 stage background across y = 0..480 (preserving full aspect!)
	if _bg_tex != null:
		if _stage["tile_bg"]:
			var tx := 0.0
			var bw := float(_bg_tex.get_width())
			while tx < stage_w:
				_world_draw.draw_texture_rect(_bg_tex, Rect2(tx, 0, bw, 480.0), false)
				tx += bw
		else:
			_world_draw.draw_texture_rect(_bg_tex, Rect2(0, 0, stage_w, 480.0), false)

	_draw_stage_setpieces(int(_stage.get("index", 0)), stage_w)

	# Draw crisp MS-Paint-Punk platforms with neon under-glow
	for p in _platforms:
		var r: Rect2 = p
		_world_draw.draw_rect(Rect2(r.position + Vector2(0, 4), r.size), Color(0, 0, 0, 0.35))
		_world_draw.draw_rect(r, Color(0.14, 0.17, 0.27))
		_world_draw.draw_rect(Rect2(r.position, Vector2(r.size.x, 6)), accent)
		_world_draw.draw_rect(r, Color.BLACK, false, 3.0)

	# Draw animated factory conveyor belts (Stage 4 & 5!)
	var draw_belt_mult := _effective_conveyor_mult()
	for c in _conveyors:
		var r: Rect2 = c["rect"]
		var spd: float = float(c["speed"]) * draw_belt_mult
		_world_draw.draw_rect(r, Color(0.18, 0.2, 0.26))
		_world_draw.draw_rect(r, Color.BLACK, false, 3.0)
		var step := 28.0
		var shift := fposmod(_conveyor_anim * spd, step)
		var x := r.position.x + shift
		while x < r.position.x + r.size.x - 6.0:
			var dir := 1.0 if spd >= 0.0 else -1.0
			var cy := r.position.y + r.size.y * 0.5
			_world_draw.draw_line(Vector2(x - dir * 5.0, cy - 4.0), Vector2(x + dir * 5.0, cy), Color(1.0, 0.85, 0.1), 2.5)
			_world_draw.draw_line(Vector2(x - dir * 5.0, cy + 4.0), Vector2(x + dir * 5.0, cy), Color(1.0, 0.85, 0.1), 2.5)
			x += step

	# Draw physical Exit Gate / BOSS Door (Locked hazard gate BEFORE clear -> Pulsing Neon-Green Portal AFTER clear!)
	if not _stage["is_boss"] and not GameData.endless_mode:
		var fnt := ThemeDB.fallback_font
		var gx := float(_stage["ground_y"])
		var gate_rect := Rect2(_exit_x - 36.0, gx - 134.0, 72.0, 134.0)
		var portal_pos := Vector2(_exit_x, gx - 72.0)
		if _stage_cleared:
			var pulse := 0.5 + 0.5 * sin(_conveyor_anim * 7.0)
			var open_col := Color(0.22, 1.0, 0.35)
			_world_draw.draw_rect(gate_rect, Color(0.06, 0.16, 0.1, 0.88))
			_world_draw.draw_rect(gate_rect, open_col, false, 4.0)
			_world_draw.draw_circle(portal_pos, 52.0 + pulse * 14.0, Color(open_col.r, open_col.g, open_col.b, 0.28))
			_world_draw.draw_arc(portal_pos, 40.0 + pulse * 8.0, 0.0, TAU, 32, open_col, 5.0)
			_world_draw.draw_arc(portal_pos, 24.0, 0.0, TAU, 24, Color.WHITE, 3.0)
			var open_txt := "BOSS DOOR >>>" if _stage["has_bananalator"] else "EXIT OPEN >>>"
			_world_draw.draw_rect(Rect2(_exit_x - 68.0, gx - 166.0, 136.0, 22.0), Color(0.04, 0.12, 0.06, 0.9))
			_world_draw.draw_rect(Rect2(_exit_x - 68.0, gx - 166.0, 136.0, 22.0), open_col, false, 2.0)
			_world_draw.draw_string(fnt, Vector2(_exit_x - 54.0, gx - 150.0), open_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, open_col)
		else:
			var blink := 0.5 + 0.5 * sin(_conveyor_anim * 6.0)
			var lock_col := Color(1.0, 0.32, 0.18)
			var warn_col := Color(1.0, 0.78, 0.12)
			# Heavy steel locked gate body
			_world_draw.draw_rect(gate_rect, Color(0.16, 0.1, 0.12, 0.94))
			# Amber/Red hazard diagonal bars inside gate
			for i in range(5):
				var sy := gx - 122.0 + float(i) * 24.0
				_world_draw.draw_line(Vector2(_exit_x - 32.0, sy + 14.0), Vector2(_exit_x + 32.0, sy), warn_col if i % 2 == 0 else lock_col, 5.0)
			_world_draw.draw_rect(gate_rect, lock_col, false, 4.0)
			# Crisp Padlock icon in center
			_world_draw.draw_arc(portal_pos + Vector2(0, -10.0), 11.0, PI, TAU, 16, warn_col, 4.0)
			_world_draw.draw_rect(Rect2(portal_pos + Vector2(-15.0, -10.0), Vector2(30.0, 24.0)), warn_col)
			_world_draw.draw_rect(Rect2(portal_pos + Vector2(-15.0, -10.0), Vector2(30.0, 24.0)), Color.BLACK, false, 2.5)
			_world_draw.draw_circle(portal_pos + Vector2(0, 1.0), 4.0, Color.BLACK)
			# Red beacon light on top
			_world_draw.draw_circle(Vector2(_exit_x, gx - 140.0), 6.0 + blink * 2.5, Color(1.0, 0.2, 0.15, 0.65 + blink * 0.35))
			# Clear locked gate banner
			_world_draw.draw_rect(Rect2(_exit_x - 108.0, gx - 172.0, 216.0, 22.0), Color(0.12, 0.04, 0.05, 0.92))
			_world_draw.draw_rect(Rect2(_exit_x - 108.0, gx - 172.0, 216.0, 22.0), lock_col, false, 2.0)
			_world_draw.draw_string(fnt, Vector2(_exit_x - 98.0, gx - 157.0), "EXIT LOCKED — CLEAR OBJECTIVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, warn_col)


func get_encounter_telemetry() -> Dictionary:
	if _act1_encounter != null and is_instance_valid(_act1_encounter):
		return _act1_encounter.call("get_telemetry_report")
	return {}


func is_stage_cleared() -> bool:
	return _stage_cleared


func get_locked_gate_blocks() -> int:
	return locked_gate_blocks


func get_exit_x() -> float:
	return _exit_x


func _min_player_dist(spawn_x: float, player_xs: Array[float]) -> float:
	var best := INF
	for px in player_xs:
		best = minf(best, absf(spawn_x - px))
	return best


func _pick_safe_enemy_spawn_x(stage_w: float) -> float:
	const MIN_PLAYER_CLEARANCE := 280.0
	var player_xs: Array[float] = []
	if _player != null and is_instance_valid(_player):
		player_xs.append(_player.global_position.x)
	if _player2 != null and is_instance_valid(_player2):
		player_xs.append(_player2.global_position.x)
	if player_xs.is_empty():
		return stage_w * 0.5

	var min_px := player_xs[0]
	var max_px := player_xs[0]
	for px in player_xs:
		min_px = minf(min_px, px)
		max_px = maxf(max_px, px)

	var offset := _stage_rng.randf_range(440.0, 580.0)
	var right_x := clampf(max_px + offset, 60.0, stage_w - 60.0)
	var left_x := clampf(min_px - offset, 60.0, stage_w - 60.0)
	var right_safe := _min_player_dist(right_x, player_xs) >= MIN_PLAYER_CLEARANCE
	var left_safe := _min_player_dist(left_x, player_xs) >= MIN_PLAYER_CLEARANCE
	var prefer_right := _stage_rng.randf() < 0.72
	if prefer_right:
		if right_safe:
			return right_x
		if left_safe:
			return left_x
	else:
		if left_safe:
			return left_x
		if right_safe:
			return right_x

	# If one side was wall-clamped and players are separated, maximize minimum clearance.
	var best_x := right_x
	var best_dist := _min_player_dist(best_x, player_xs)
	for cand in [left_x, 60.0, stage_w - 60.0, (min_px + max_px) * 0.5]:
		var d := _min_player_dist(cand, player_xs)
		if d > best_dist:
			best_dist = d
			best_x = cand
	return best_x


func _spawn_enemy(forced_pos: Vector2 = Vector2.ZERO) -> void:
	var kinds: Array = _stage["enemies"]
	var k: String = kinds[_stage_rng.randi() % kinds.size()]
	var e := CharacterBody2D.new()
	e.set_script(_enemy_script)
	e.set("kind", k)
	e.set("stage_width", float(_stage["width"]))
	e.set("gravity_scale", float(_stage["gravity_scale"]))
	e.set("ground_y", float(_stage["ground_y"]))

	if forced_pos != Vector2.ZERO:
		e.global_position = forced_pos
	else:
		var sx := _pick_safe_enemy_spawn_x(float(_stage["width"]))
		e.global_position = Vector2(sx, float(_stage["ground_y"]) - 55.0)

	e.enemy_killed.connect(_on_enemy_killed)
	add_child(e)


func _catch_forest_parcel(collector: CharacterBody2D = null) -> void:
	_forest_parcel_active = false
	_forest_parcel_cd = 16.0
	GameData.add_score(250)
	GameData.bananas += 3
	GameData.stats_changed.emit()
	AudioEngine.play_synth("unlock", 1.05, 1.15, -4.0)
	var pos: Vector2 = collector.global_position if collector != null else _forest_parcel_pos
	Juice.spawn_burst(self, pos, Color(1.0, 0.85, 0.2), 14, 210.0, 260.0, 4.5)
	Juice.spawn_floating_text(self, pos + Vector2(0, -54), "CARGO SAVED! +250", Color(1.0, 0.88, 0.2), 18)


func _step_stage_setpieces(delta: float) -> void:
	var idx: int = int(_stage.get("index", 0))
	var stage_w: float = float(_stage["width"])
	var gy: float = float(_stage["ground_y"])
	if idx == 1 and not GameData.endless_mode:
		if _forest_parcel_active:
			_forest_parcel_pos.y += 48.0 * delta
			_forest_parcel_pos.x = clampf(_forest_parcel_pos.x + sin(_conveyor_anim * 2.1) * 28.0 * delta, 120.0, stage_w - 220.0)
			for n in get_tree().get_nodes_in_group("player"):
				if n is CharacterBody2D and is_instance_valid(n) and not bool(n.get("is_downed")):
					if (n as CharacterBody2D).global_position.distance_to(_forest_parcel_pos) <= 58.0:
						_catch_forest_parcel(n as CharacterBody2D)
						break
			if _forest_parcel_active and _forest_parcel_pos.y >= gy - 18.0:
				_forest_parcel_active = false
				_forest_parcel_cd = 12.0
		else:
			_forest_parcel_cd -= delta
			if _forest_parcel_cd <= 0.0 and _player != null and is_instance_valid(_player):
				_forest_parcel_active = true
				var drop_x := _player.global_position.x + _stage_rng.randf_range(120.0, 380.0)
				_forest_parcel_pos = Vector2(clampf(drop_x, 280.0, stage_w - 320.0), 68.0)
	elif idx == 2 and not GameData.endless_mode:
		_tram_x += 165.0 * delta
		if _tram_x > stage_w + 260.0:
			_tram_x = -220.0
			_tram_dropped = false
		if not _tram_dropped:
			for n in get_tree().get_nodes_in_group("player"):
				if n is CharacterBody2D and is_instance_valid(n) and not bool(n.get("is_downed")):
					var pb := n as CharacterBody2D
					if absf(pb.global_position.x - _tram_x) < 90.0 and pb.global_position.y < 195.0:
						_tram_dropped = true
						var bonus := Area2D.new()
						bonus.set_script(_pickup_script)
						bonus.global_position = Vector2(_tram_x, 96.0)
						bonus.set("kind", "banana")
						bonus.set("velocity", Vector2(signf(pb.global_position.x - _tram_x) * 60.0, 90.0))
						bonus.set("ground_y", gy)
						call_deferred("add_child", bonus)
						AudioEngine.play_synth("banana_parry", 1.15, 1.25, -5.0)
						Juice.spawn_floating_text(self, Vector2(_tram_x, 120.0), "TRAM DROP!", Color(0.0, 0.96, 1.0), 16)
						break
	elif idx == 4:
		_elevator_floor = clampi(1 + int(_conveyor_anim * 0.35), 1, 12)


func _draw_stage_setpieces(idx: int, stage_w: float) -> void:
	var fnt := ThemeDB.fallback_font
	if idx == 1:
		for i in range(10):
			var mx := fposmod(float(i) * 317.0 + _conveyor_anim * 16.0, stage_w)
			var my := 115.0 + 38.0 * sin(_conveyor_anim * 1.4 + float(i))
			_world_draw.draw_circle(Vector2(mx, my), 3.0, Color(0.75, 1.0, 0.35, 0.38))
		if _forest_parcel_active:
			var p := _forest_parcel_pos
			var canopy := p + Vector2(0, -34)
			_world_draw.draw_arc(canopy, 22.0, PI, TAU, 16, Color(1.0, 0.5, 0.12), 8.0)
			_world_draw.draw_line(canopy + Vector2(-18, 0), p + Vector2(-10, -8), Color(0.95, 0.9, 0.7), 2.0)
			_world_draw.draw_line(canopy + Vector2(18, 0), p + Vector2(10, -8), Color(0.95, 0.9, 0.7), 2.0)
			_world_draw.draw_rect(Rect2(p - Vector2(13, 11), Vector2(26, 22)), Color("171124"))
			_world_draw.draw_rect(Rect2(p - Vector2(10, 8), Vector2(20, 16)), Color(1.0, 0.85, 0.2))
			_world_draw.draw_rect(Rect2(p - Vector2(3, 8), Vector2(6, 16)), Color(1.0, 0.45, 0.12))
	elif idx == 2:
		_world_draw.draw_line(Vector2(0, 72), Vector2(stage_w, 72), Color(0.08, 0.12, 0.22), 7.0)
		_world_draw.draw_line(Vector2(0, 72), Vector2(stage_w, 72), Color(0.0, 0.95, 1.0, 0.55), 2.0)
		if _tram_x >= -140.0 and _tram_x <= stage_w + 140.0:
			var car := Rect2(_tram_x - 44.0, 50.0, 88.0, 32.0)
			_world_draw.draw_rect(car, Color("171124"))
			_world_draw.draw_rect(Rect2(car.position + Vector2(3, 3), car.size - Vector2(6, 6)), Color(0.18, 0.3, 0.52))
			_world_draw.draw_rect(Rect2(_tram_x - 32.0, 57.0, 64.0, 11.0), Color(0.0, 0.96, 1.0))
			_world_draw.draw_colored_polygon(
				PackedVector2Array([Vector2(_tram_x + 44, 60), Vector2(_tram_x + 128, 42), Vector2(_tram_x + 128, 92)]),
				Color(0.55, 0.98, 1.0, 0.14)
			)
	elif idx == 4:
		var sx := 240.0
		while sx < stage_w:
			_world_draw.draw_rect(Rect2(sx - 10.0, 0.0, 20.0, 420.0), Color(0.12, 0.1, 0.24, 0.52))
			var streak := fposmod(_conveyor_anim * 190.0, 420.0)
			_world_draw.draw_line(Vector2(sx, streak), Vector2(sx, streak + 28.0), Color(0.68, 0.45, 1.0, 0.65), 3.0)
			_world_draw.draw_rect(Rect2(sx - 30.0, 88.0, 60.0, 22.0), Color("171124"))
			_world_draw.draw_rect(Rect2(sx - 30.0, 88.0, 60.0, 22.0), Color(0.68, 0.45, 1.0), false, 2.0)
			_world_draw.draw_string(fnt, Vector2(sx - 30.0, 104.0), "FL %02d" % _elevator_floor, HORIZONTAL_ALIGNMENT_CENTER, 60.0, 12, Color(0.85, 0.72, 1.0))
			sx += 480.0
	elif idx == 5:
		if is_instance_valid(_boss_ref) and int(_boss_ref.get("counter_hits")) > 0:
			_world_draw.draw_rect(Rect2(198.0, 250.0, 84.0, 24.0), Color("171124"))
			_world_draw.draw_rect(Rect2(198.0, 250.0, 84.0, 24.0), Color(0.0, 0.96, 1.0), false, 2.0)
			_world_draw.draw_string(fnt, Vector2(198.0, 267.0), "YEAH!", HORIZONTAL_ALIGNMENT_CENTER, 84.0, 14, Color(1.0, 0.92, 0.25))


func _spawn_boss() -> void:
	if _boss_spawned:
		return
	_boss_spawned = true
	var boss := CharacterBody2D.new()
	_boss_ref = boss
	boss.set_script(_boss_script)
	boss.global_position = Vector2(960.0, 260.0)
	boss.set("arena_width", float(_stage["width"]))
	boss.set("gravity_scale", float(_stage["gravity_scale"]))
	boss.boss_hp_changed.connect(func(hp: float, mhp: float, ph: int) -> void:
		_hud.update_boss_bar(hp, mhp, ph)
	)
	boss.summon_minions.connect(func(bpos: Vector2) -> void:
		if get_tree().get_nodes_in_group("enemies").size() < 5:
			_spawn_enemy(Vector2(240.0, 320.0)) # Emerges from the yellow pyramid door!
			_spawn_enemy(Vector2(clampf(bpos.x - 120.0, 120.0, 1100.0), 320.0))
	)
	boss.boss_defeated.connect(_on_boss_defeated)
	add_child(boss)


func _start_next_endless_wave() -> void:
	endless_wave += 1
	GameData.endless_wave = endless_wave
	endless_wave_kills = 0
	endless_wave_goal = mini(30, 7 + endless_wave * 3)
	endless_overclock = endless_overclock_armed
	endless_overclock_armed = false
	var announce_pos := _player.global_position + Vector2(0, -70) if is_instance_valid(_player) else Vector2(480.0, 260.0)
	if endless_overclock:
		GameData.endless_overclock_waves += 1
		_socket_surge_timer = maxf(_socket_surge_timer, 12.0)
		AudioEngine.play_synth("unlock", 1.0, 1.15, -2.0)
		Juice.spawn_floating_text(self, announce_pos, "WAVE %d — 2× OVERCLOCK!" % endless_wave, Color(1.0, 0.45, 0.2), 20)
	else:
		AudioEngine.play_synth("banana", 0.95, 1.08, -4.0)
		Juice.spawn_floating_text(self, announce_pos, "WAVE %d START!" % endless_wave, Color(0.25, 1.0, 0.35), 18)
	_update_objective_text()


func _finish_endless_wave() -> void:
	endless_breather = 6.0
	var bonus := 300 if endless_overclock else 150
	GameData.add_score(bonus)
	AudioEngine.play_synth("unlock", 0.95, 1.05, -2.0)
	var announce_pos := _player.global_position + Vector2(0, -72) if is_instance_valid(_player) else Vector2(480.0, 260.0)
	Juice.spawn_floating_text(self, announce_pos, "WAVE %d CLEARED! SOCKET = 2× RISK!" % endless_wave, Color(0.0, 0.96, 1.0), 18)
	var stage_w := float(_stage["width"])
	var gx := float(_stage["ground_y"])
	var drop_cx := stage_w * 0.5
	for kind_off in [["health", -42.0], ["ammo", 42.0]]:
		var p := Area2D.new()
		p.set_script(_pickup_script)
		p.global_position = Vector2(drop_cx + float(kind_off[1]), gx - 56.0)
		p.set("kind", str(kind_off[0]))
		p.set("velocity", Vector2(float(kind_off[1]) * 1.4, -200.0))
		p.set("ground_y", gx)
		call_deferred("add_child", p)
	if endless_overclock:
		for bx in [-84.0, 84.0]:
			var bp := Area2D.new()
			bp.set_script(_pickup_script)
			bp.global_position = Vector2(drop_cx + bx, gx - 56.0)
			bp.set("kind", "banana")
			bp.set("velocity", Vector2(bx * 1.2, -210.0))
			bp.set("ground_y", gx)
			call_deferred("add_child", bp)
	for sock in get_tree().get_nodes_in_group("power_sockets"):
		if is_instance_valid(sock) and sock.has_method("reset_socket"):
			sock.call("reset_socket")
	_update_objective_text()


func _on_enemy_killed(_pos: Vector2, _kind: String) -> void:
	if GameData.endless_mode:
		if endless_overclock:
			GameData.add_score(100)
		endless_wave_kills += 1
		if endless_wave_kills >= endless_wave_goal and endless_breather <= 0.0:
			_finish_endless_wave()
			return
	_check_stage_objective()


func _on_prop_destroyed(prop_kind: String, _pos: Vector2) -> void:
	if prop_kind == "core":
		_cores_remaining = maxi(0, _cores_remaining - 1)
		_check_stage_objective()


func _on_lore_activated(lore_id: String) -> void:
	var info := GameData.discover_lore(lore_id)
	if not info.is_empty():
		_hud.show_lore_toast(str(info["title"]), str(info["text"]))


func _effective_conveyor_mult() -> float:
	if is_instance_valid(_mid_boss) and str(_mid_boss.get("boss_id")) == "bananalator_overseer" and float(_mid_boss.get("counter_window")) > 0.0:
		return 0.0
	if _socket_surge_timer > 0.0:
		return 1.45
	return _conveyor_dir_mult


func _on_socket_powered(pos: Vector2) -> void:
	GameData.act_sockets += 1
	GameData.add_score(250)
	for p_node in get_tree().get_nodes_in_group("player"):
		if p_node is CharacterBody2D and is_instance_valid(p_node) and not bool(p_node.get("is_downed")):
			p_node.set("jet_fuel", float(p_node.get("max_jet_fuel")))
	var gx := float(_stage["ground_y"])
	for bx in [-24.0, 24.0]:
		var b := Area2D.new()
		b.set_script(_pickup_script)
		b.global_position = pos
		b.set("kind", "banana")
		b.set("velocity", Vector2(bx * 3.0, -180.0))
		b.set("ground_y", gx)
		call_deferred("add_child", b)
	if not _stage["is_boss"] and not GameData.endless_mode and not _stage_cleared:
		GameData.stage_kills = mini(int(_stage["kills_goal"]), GameData.stage_kills + 2)
		_check_stage_objective()
	if GameData.endless_mode:
		endless_overclock_armed = true
		Juice.spawn_floating_text(self, pos + Vector2(0, -76), "2× OVERCLOCK ARMED!", Color(1.0, 0.45, 0.2), 18)
		_update_objective_text()
	if not _conveyors.is_empty():
		_socket_surge_timer = 6.0


func _spawn_mid_boss(mid_id: String) -> void:
	_mid_boss_spawned = true
	_mid_boss_alive = true
	if _stage["has_bananalator"]:
		_conveyor_dir_mult = -1.35 # Factory Overdrive reverses conveyor belts!
	var mb := CharacterBody2D.new()
	_mid_boss = mb
	mb.set_script(_mini_boss_script)
	mb.set("boss_id", mid_id)
	mb.set("stage_width", float(_stage["width"]))
	mb.set("gravity_scale", float(_stage["gravity_scale"]))
	mb.set("ground_y", float(_stage["ground_y"]))
	var player_x := _player.global_position.x if is_instance_valid(_player) else 480.0
	var spawn_x := clampf(player_x + 360.0, 200.0, float(_stage["width"]) - 200.0)
	mb.global_position = Vector2(spawn_x, float(_stage["ground_y"]) - 120.0)
	mb.mid_boss_hp_changed.connect(func(bname: String, hp: float, mhp: float) -> void:
		_hud.update_named_boss_bar(bname, hp, mhp)
	)
	mb.mid_boss_defeated.connect(func(_pos: Vector2) -> void:
		_mid_boss_alive = false
		_mid_boss = null
		if _stage["has_bananalator"]:
			_conveyor_dir_mult = 1.0
		_check_stage_objective()
	)
	call_deferred("add_child", mb)
	_update_objective_text()


func _check_stage_objective() -> void:
	if _stage["is_boss"] or GameData.endless_mode:
		_update_objective_text()
		return
	var goal := int(_stage["kills_goal"])
	if GameData.stage_kills >= goal and _cores_remaining <= 0:
		var mid_id: String = str(_stage.get("mid_boss", ""))
		if mid_id != "" and not _mid_boss_spawned:
			_spawn_mid_boss(mid_id)
			return
		if not _mid_boss_alive and not _stage_cleared:
			_stage_cleared = true
			AudioEngine.play_synth("unlock", 0.95, 1.05, -2.0)
			Juice.add_shake(0.3)
			var banner_pos := (_player.global_position if is_instance_valid(_player) else Vector2(480.0, float(_stage["ground_y"]) - 60.0)) + Vector2(0, -70)
			Juice.spawn_floating_text(self, banner_pos, "EXIT UNLOCKED! ROLL RIGHT >>>", Color(0.25, 1.0, 0.35), 22)
	_update_objective_text()


func _update_objective_text() -> void:
	if GameData.endless_mode:
		if endless_breather > 0.0:
			if endless_overclock_armed:
				_hud.set_objective("2× OVERCLOCK ARMED! WAVE %d IN %ds" % [endless_wave + 1, ceili(endless_breather)], false)
			else:
				_hud.set_objective("WAVE %d CLEAR · %ds · SOCKET = 2× RISK!" % [endless_wave, ceili(endless_breather)], false)
		elif endless_overclock:
			_hud.set_objective("HORDE WAVE %d [2× OVERCLOCK] · %d/%d" % [endless_wave, endless_wave_kills, endless_wave_goal], false)
		else:
			_hud.set_objective("HORDE WAVE %d · APES %d/%d" % [endless_wave, endless_wave_kills, endless_wave_goal], false)
	elif _stage["is_boss"]:
		_hud.set_objective("FINAL ACT · DEFEAT KING BANANALATOR!", false)
	elif _mid_boss_alive:
		_hud.set_objective("%s · DEFEAT ACT MID-BOSS!" % _stage["code"], false)
	elif _stage_cleared:
		var target_txt := "ENTER BOSS DOOR >>>" if _stage["has_bananalator"] else "ROLL TO EXIT >>>"
		_hud.set_objective("%s · %s" % [_stage["code"], target_txt], true)
	elif _cores_remaining > 0:
		_hud.set_objective("%s · APES %d/%d · CORES %d/3" % [_stage["code"], mini(GameData.stage_kills, int(_stage["kills_goal"])), int(_stage["kills_goal"]), 3 - _cores_remaining], false)
	else:
		_hud.set_objective("%s · APES %d/%d" % [_stage["code"], GameData.stage_kills, int(_stage["kills_goal"])], false)


func _complete_stage() -> void:
	_paused = false
	get_tree().paused = true
	if not GameData.endless_mode:
		GameData.mark_stage_cleared(GameData.stage_index)
	AudioEngine.play_synth("unlock", 1.0, 1.15, -2.0)
	if GameData.practice_mode:
		_hud.show_practice_clear()
	else:
		_hud.open_shop()
	SeatInput.clear_all_states()
	_sync_input_context()


func _on_boss_defeated(_pos: Vector2) -> void:
	if GameData.practice_mode:
		_complete_stage()
		return
	_stage_cleared = true
	if not GameData.endless_mode:
		GameData.mark_stage_cleared(GameData.stage_index)
	_hud.update_boss_bar(0.0, 1.0, 3)
	for child in get_children():
		if child is Area2D and is_instance_valid(child) and child.has_method("deflect_by_player"):
			child.queue_free()
	for p_node in get_tree().get_nodes_in_group("player"):
		if p_node is Node and is_instance_valid(p_node):
			p_node.set("_invuln_timer", 2.0)
	await get_tree().create_timer(1.4).timeout
	if not is_inside_tree() or _game_over:
		return
	_game_over = true
	_paused = false
	SeatInput.cancel_disconnect_prompt()
	_hud.hide_disconnect_prompt()
	_sync_input_context()
	AudioEngine.play_music("menu")
	if not _suppress_cutscenes:
		_cutscene.play_cutscene("victory_escape")
		_sync_input_context()
		await _cutscene.cutscene_finished
		if not is_inside_tree():
			return
	get_tree().paused = true
	_hud.show_victory()
	_sync_input_context()


func _on_player_died() -> void:
	_game_over = true
	_paused = false
	SeatInput.cancel_disconnect_prompt()
	_hud.set_paused_ui(false)
	_hud.hide_disconnect_prompt()
	get_tree().paused = true
	AudioEngine.play_music("none")
	_hud.show_gameover()
	_sync_input_context()
