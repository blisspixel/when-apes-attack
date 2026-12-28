extends CharacterBody2D

## Frodo — The Jetpack-Wheelchair Hero of Planet Simia-9!
## Features Wheelchair-Fu movement:
##   - Momentum roll + Wheelie Dash (Shift) with i-frames & ape-ramming
##   - Crisp jump (coyote time + jump buffer) + Hold Space for Jetpack Hover
##   - Mid-air kills refund Jetpack fuel!
##   - 360° Mouse Aim OR classic 2000 4/8-way Arrow Key shooting
##   - Nick Seal's 4 weapons from weapons.cpp with distinct recoil physics!

signal player_died
signal weapon_fired(weapon_id: String)

const BASE_SPEED := 335.0
const JUMP_VELOCITY := -470.0
const BASE_GRAVITY := 1180.0
const JETPACK_THRUST := 1560.0
const DASH_SPEED := 740.0
const DASH_DURATION := 0.21
const DASH_BUFFER_TIME := 0.10
const JUMP_CUT_MULT := 0.56
const APEX_VEL_BAND := 75.0
const APEX_GRAV_MULT := 0.62
const APEX_ACCEL_MULT := 1.22

var player_id: int = 0 # 0 = P1 (Frodo), 1 = P2 (Turbo-Chair P2)
var gravity_scale: float = 1.0
var stage_width: float = 2240.0
var conveyor_push: float = 0.0

var facing: float = 1.0
var aim_dir: Vector2 = Vector2.RIGHT
var jet_fuel: float = 100.0
var max_jet_fuel: float = 100.0
var is_jetpacking: bool = false
var is_dashing: bool = false
var is_slamming: bool = false
var teammate: CharacterBody2D
var is_downed: bool = false
var _revive_progress: float = 0.0
var _is_braking: bool = false
var _p2_jump_prev: bool = false
var _p2_dash_prev: bool = false

var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _jump_cut_applied: bool = false
var _dash_buffer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _fire_cooldown: float = 0.0
var _invuln_timer: float = 0.0
var _muzzle_anim_timer: float = 0.0
var _flash_timer: float = 0.0
var _sputter_cd: float = 0.0
var _chirp_cd: float = 0.0
var _was_on_floor: bool = false
var _using_mouse_aim: bool = false
var _afterimage_timer: float = 0.0
var _rammed_ids: Dictionary = {}
var _rng: RandomNumberGenerator

var _visual: Node2D
var _sprite: Sprite2D
var _jet_particles: CPUParticles2D
var _dash_area: Area2D
var _shader_mat: ShaderMaterial
var _laser_script := preload("res://scripts/vfx/laser_beam.gd")
var _bullet_script := preload("res://scripts/entities/bullet.gd")


func _ready() -> void:
	_rng = GameData.make_entity_rng(500 + player_id)
	add_to_group("player")
	collision_layer = 2 # player
	collision_mask = 1 # world
	z_index = 20

	# Solid physics hitbox aligned with Frodo's wheelchair
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(46, 58)
	col.shape = rect
	col.position = Vector2(0, 4)
	add_child(col)

	_visual = Node2D.new()
	add_child(_visual)

	# Authentic July 2000 Frodo jetpack-wheelchair sprite sheet (72x71 per frame, 6 frames)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/frodo.png")
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(0, 0, 72, 71)
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = load("res://assets/shaders/hit_flash.gdshader")
	if player_id == 1:
		_shader_mat.set_shader_parameter("tint_color", Color(0.45, 1.05, 1.35))
		_shader_mat.set_shader_parameter("outline_glow", 0.55)
		_shader_mat.set_shader_parameter("glow_color", Color(0.0, 0.96, 1.0))
	_sprite.material = _shader_mat
	_visual.add_child(_sprite)

	# Jetpack thruster exhaust particles mounted on the back of Frodo's wheelchair
	_jet_particles = CPUParticles2D.new()
	_jet_particles.emitting = false
	_jet_particles.amount = 28
	_jet_particles.lifetime = 0.26
	_jet_particles.direction = Vector2(0, 1)
	_jet_particles.spread = 24.0
	_jet_particles.initial_velocity_min = 140.0
	_jet_particles.initial_velocity_max = 260.0
	_jet_particles.gravity = Vector2(0, 120.0)
	_jet_particles.scale_amount_min = 4.0
	_jet_particles.scale_amount_max = 8.5
	var grad := Gradient.new()
	grad.add_point(0.0, Color(0.6, 0.98, 1.0, 1.0))
	grad.add_point(0.35, Color(1.0, 0.82, 0.15, 0.95))
	grad.add_point(0.75, Color(1.0, 0.3, 0.05, 0.7))
	grad.add_point(1.0, Color(0.2, 0.2, 0.2, 0.0))
	_jet_particles.color_ramp = grad
	_visual.add_child(_jet_particles)

	# Wheelie-ram hitbox for smashing into apes during Dash
	_dash_area = Area2D.new()
	_dash_area.collision_layer = 0
	_dash_area.collision_mask = 4 # enemies
	var dcol := CollisionShape2D.new()
	var drect := RectangleShape2D.new()
	drect.size = Vector2(68, 62)
	dcol.shape = drect
	_dash_area.add_child(dcol)
	add_child(_dash_area)

	_refresh_upgrade_stats()


func _refresh_upgrade_stats() -> void:
	max_jet_fuel = 150.0 if GameData.has_upgrade("twin_jet") else 100.0
	jet_fuel = minf(jet_fuel, max_jet_fuel)


func _unhandled_input(event: InputEvent) -> void:
	if player_id == 1:
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_using_mouse_aim = true
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				GameData.cycle_weapon(-1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				GameData.cycle_weapon(1)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			GameData.select_weapon("pistol")
		elif event.keycode == KEY_2:
			GameData.select_weapon("shotgun")
		elif event.keycode == KEY_3:
			GameData.select_weapon("minigun")
		elif event.keycode == KEY_4:
			GameData.select_weapon("lasergun")
		elif event.is_action_pressed("weapon_next"):
			GameData.cycle_weapon(1)
		elif event.is_action_pressed("weapon_prev"):
			GameData.cycle_weapon(-1)


func _read_inputs() -> Dictionary:
	var pad := SeatInput.consume_seat_controls(player_id)
	if player_id == 0:
		var kb_move_x := Input.get_axis("move_left", "move_right")
		return {
			"move_x": clampf(kb_move_x + float(pad["move_x"]), -1.0, 1.0),
			"jump_just": Input.is_action_just_pressed("jump") or bool(pad["jump_just"]),
			"jump_held": Input.is_action_pressed("jump") or bool(pad["jump_held"]),
			"dash_just": Input.is_action_just_pressed("dash") or bool(pad["dash_just"]),
			"brake_held": Input.is_action_pressed("brake") or bool(pad["brake_held"]),
			"aim_vec": pad["aim_vec"],
			"fire_held": bool(pad["fire_held"]),
			"kb_fire": false,
		}
	# Player 2: Assigned Seat 1 gamepad OR shared keyboard (IJKL + O dash + U fire)!
	var kb_x := (
		float(Input.is_key_pressed(GameData.controls.keys[8]))
		- float(Input.is_key_pressed(GameData.controls.keys[7]))
	)
	var kb_j_held := Input.is_key_pressed(GameData.controls.keys[9])
	var kb_d_held := Input.is_key_pressed(GameData.controls.keys[10])
	var kb_j_just := kb_j_held and not _p2_jump_prev
	var kb_d_just := kb_d_held and not _p2_dash_prev
	_p2_jump_prev = kb_j_held
	_p2_dash_prev = kb_d_held
	return {
		"move_x": clampf(kb_x + float(pad["move_x"]), -1.0, 1.0),
		"jump_just": kb_j_just or bool(pad["jump_just"]),
		"jump_held": kb_j_held or bool(pad["jump_held"]),
		"dash_just": kb_d_just or bool(pad["dash_just"]),
		"brake_held": Input.is_key_pressed(GameData.controls.keys[11]) or bool(pad["brake_held"]),
		"aim_vec": pad["aim_vec"],
		"fire_held": bool(pad["fire_held"]),
		"kb_fire": Input.is_key_pressed(GameData.controls.keys[12]),
	}


func _rumble_seat(weak: float, strong: float, duration: float) -> void:
	var dev := SeatInput.get_seat_device(player_id)
	if dev >= 0:
		Juice.rumble(weak, strong, duration, dev)


func _get_hp() -> int:
	return GameData.health if player_id == 0 else GameData.p2_health


func _set_hp(val: int) -> void:
	if player_id == 0:
		GameData.health = val
	else:
		GameData.p2_health = val
	GameData.stats_changed.emit()


func revive_full() -> void:
	is_downed = false
	_revive_progress = 0.0
	_set_hp(int(GameData.max_health * 0.65))
	GameData.act_team_assists += 1
	_invuln_timer = 1.6
	AudioEngine.play_health_up()
	Juice.spawn_shockwave(get_parent(), global_position, 120.0, Color(0.25, 1.0, 0.4))
	Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -56), "TEAM REVIVE!", Color(0.25, 1.0, 0.4), 20)


func _draw() -> void:
	var fnt := ThemeDB.fallback_font
	if _dash_cooldown > 0.0 and not is_downed:
		var ready_prog := 1.0 - clampf(_dash_cooldown / 0.85, 0.0, 1.0)
		var rim_center := Vector2(-6.0 * facing, 14.0)
		draw_arc(rim_center, 16.0, -PI * 0.5, -PI * 0.5 + TAU * ready_prog, 18, Color(0.0, 0.96, 1.0, 0.72), 2.5)
	if GameData.coop_mode:
		var tag := "P1" if player_id == 0 else "P2"
		var col := Color(1.0, 0.9, 0.2) if player_id == 0 else Color(0.0, 0.96, 1.0)
		draw_rect(Rect2(-16, -61, 32, 21), Color("10142bf2"))
		draw_string(fnt, Vector2(-16, -45), tag, HORIZONTAL_ALIGNMENT_CENTER, 32, 14, col)
	if is_downed:
		var prog := clampf(_revive_progress / 1.4, 0.0, 1.0)
		draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 32, Color(1.0, 0.25, 0.3, 0.75), 3.0)
		if prog > 0.01:
			draw_arc(Vector2.ZERO, 44.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 32, Color(0.25, 1.0, 0.4), 6.0)
		draw_string(fnt, Vector2(-42, -62), "REVIVE ME!", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.35, 0.35))


func _physics_process(delta: float) -> void:
	_refresh_upgrade_stats()
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_muzzle_anim_timer = maxf(0.0, _muzzle_anim_timer - delta)
	_flash_timer = maxf(0.0, _flash_timer - delta)
	_sputter_cd = maxf(0.0, _sputter_cd - delta)
	_chirp_cd = maxf(0.0, _chirp_cd - delta)

	# Co-Op Downed & Proximity Team Revive state!
	if is_downed:
		SeatInput.consume_seat_controls(player_id)
		_jump_buffer = 0.0
		_dash_buffer = 0.0
		_p2_jump_prev = false
		_p2_dash_prev = false
		is_jetpacking = false
		is_dashing = false
		is_slamming = false
		_jet_particles.emitting = false
		velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
		velocity.y += BASE_GRAVITY * gravity_scale * delta
		_move_on_stage()
		var partner_near := false
		for p in get_tree().get_nodes_in_group("player"):
			if is_instance_valid(p) and p != self and p is Node2D and not bool(p.get("is_downed")):
				if p.global_position.distance_to(global_position) <= 85.0:
					partner_near = true
					break
		if partner_near:
			_revive_progress += delta
			if _revive_progress >= 1.4:
				revive_full()
		else:
			_revive_progress = maxf(0.0, _revive_progress - delta * 0.6)
		_sprite.modulate.a = 0.5
		queue_redraw()
		return

	var inp := _read_inputs()
	_is_braking = bool(inp["brake_held"])
	var on_floor := is_on_floor()
	inp.jump_held = GameData.controls.hover(
		player_id, inp.jump_just, inp.jump_held, on_floor, _is_braking or jet_fuel <= 1
	)
	if on_floor:
		_coyote_timer = 0.12
		if not _was_on_floor:
			_on_landed()
		# Rapidly recharge wheelchair jetpack when wheels touch ground
		var recharge := 120.0 if GameData.has_upgrade("twin_jet") else 85.0
		jet_fuel = minf(max_jet_fuel, jet_fuel + recharge * delta)
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		# Trickle recharge while falling (not jetpacking)
		if not is_jetpacking:
			var air_rec := 22.0 if GameData.has_upgrade("twin_jet") else 10.0
			jet_fuel = minf(max_jet_fuel, jet_fuel + air_rec * delta)

	if bool(inp["jump_just"]):
		_jump_buffer = 0.12
	else:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)

	# Horizontal input
	var move_x: float = float(inp["move_x"])
	var speed_mult := 1.25 if GameData.has_upgrade("turbo_tires") else 1.0
	var max_spd := BASE_SPEED * speed_mult

	# Wheelie Dash with 100 ms buffer
	if bool(inp["dash_just"]):
		_dash_buffer = DASH_BUFFER_TIME
	else:
		_dash_buffer = maxf(0.0, _dash_buffer - delta)
	if _dash_buffer > 0.0 and _dash_cooldown <= 0.0 and not is_dashing:
		_dash_buffer = 0.0
		_start_dash(move_x)

	if is_dashing:
		_dash_timer -= delta
		velocity.y *= 0.65
		if not GameData.controls.reduced:
			_spawn_afterimage(delta)
		_check_dash_ram()
		if _dash_timer <= 0.0:
			is_dashing = false
	else:
		# Smooth momentum wheelchair physics with apex hang-time control
		var in_apex := not on_floor and not is_jetpacking and not is_slamming and absf(velocity.y) < APEX_VEL_BAND
		var braking := bool(inp["brake_held"]) and on_floor
		var accel := 2200.0 if on_floor else (1350.0 * (APEX_ACCEL_MULT if in_apex else 1.0))
		var decel := 2800.0 if braking else (1650.0 if on_floor else 420.0)
		if absf(move_x) > 0.05:
			velocity.x = move_toward(velocity.x, move_x * max_spd + conveyor_push, accel * delta)
			if not _using_mouse_aim or player_id == 1:
				facing = signf(move_x)
		else:
			velocity.x = move_toward(velocity.x, conveyor_push, decel * delta)
		if braking and absf(velocity.x) > 190.0 and _chirp_cd <= 0.0:
			_chirp_cd = 0.35
			AudioEngine.play_synth("chirp", 0.94, 1.08, -12.0)
			if not GameData.controls.reduced:
				Juice.spawn_burst(get_parent(), global_position + Vector2(0, 24), Color(0.85, 0.85, 0.78), 3, 95.0, 140.0, 3.0)

		# Jump with coyote time & buffering
		if _jump_buffer > 0.0 and _coyote_timer > 0.0:
			velocity.y = JUMP_VELOCITY * sqrt(gravity_scale)
			_coyote_timer = 0.0
			_jump_buffer = 0.0
			_jump_cut_applied = false
			_visual.scale = Vector2(0.84, 1.2)
			AudioEngine.play_synth("dash", 1.15, 1.35, -10.0)
			Juice.spawn_burst(get_parent(), global_position + Vector2(0, 28), Color(0.9, 0.9, 0.8), 7, 130.0, 220.0, 4.0)

		# Jetpack Hover! (Hold Space / A while airborne)
		is_jetpacking = false
		if bool(inp["jump_held"]) and not on_floor and velocity.y > -260.0 and jet_fuel > 1.0:
			is_jetpacking = true
			_jump_cut_applied = true
			var burn := 52.0 if GameData.has_upgrade("twin_jet") else 68.0
			jet_fuel = maxf(0.0, jet_fuel - burn * delta)
			velocity.y -= JETPACK_THRUST * delta
			velocity.y = maxf(velocity.y, -330.0)
			if jet_fuel < max_jet_fuel * 0.22 and _sputter_cd <= 0.0:
				_sputter_cd = 0.28
				AudioEngine.play_synth("sputter", 0.92, 1.08, -11.0)
				if not GameData.controls.reduced:
					Juice.spawn_burst(get_parent(), global_position + Vector2(-facing * 18.0, 6.0), Color(1.0, 0.65, 0.2), 2, 110.0, 120.0, 3.5)

		# Variable jump height on early button release (Hold hover mode only)
		if not on_floor and not is_jetpacking and not _jump_cut_applied and velocity.y < -150.0 and not bool(inp["jump_held"]) and not GameData.controls.toggle[player_id]:
			velocity.y *= JUMP_CUT_MULT
			_jump_cut_applied = true

		# Fast-fall / Orbital Wheel-Slam (Hold S / B in mid-air)
		if bool(inp["brake_held"]) and not on_floor and not is_jetpacking:
			velocity.y += BASE_GRAVITY * 1.4 * delta
			if GameData.has_upgrade("air_slam") and velocity.y > 420.0:
				is_slamming = true

		# Apply gravity with gentle apex hang time for mid-air control
		var apex_now := not on_floor and not is_jetpacking and not is_slamming and absf(velocity.y) < APEX_VEL_BAND
		var grav_mult := APEX_GRAV_MULT if apex_now else 1.0
		velocity.y += BASE_GRAVITY * gravity_scale * grav_mult * delta
		velocity.y = minf(velocity.y, 820.0)

	# Aim & Shooting
	_update_aim_and_fire(inp)

	_move_on_stage()
	if global_position.y < 36.0:
		global_position.y = 36.0
		velocity.y = maxf(0.0, velocity.y)

	_was_on_floor = on_floor
	conveyor_push = 0.0
	_update_visuals(delta, move_x)
	queue_redraw()


func _move_on_stage() -> void:
	var before := global_position.x
	move_and_slide()
	global_position.x = clampf(global_position.x, 38.0, stage_width - 38.0)
	if not is_instance_valid(teammate):
		return
	# At minimum zoom the viewport spans 1,231 world pixels. Stop only
	# outward movement, so a partner can always turn back for a revive.
	var other := teammate.global_position.x
	var span := maxf(1000.0, absf(before - other))
	if absf(global_position.x - other) > span:
		global_position.x = clampf(global_position.x, other - span, other + span)
		velocity.x = 0.0


func _start_dash(move_x: float) -> void:
	is_dashing = true
	_rammed_ids.clear()
	_dash_timer = DASH_DURATION
	_dash_cooldown = 0.55 if GameData.has_upgrade("turbo_tires") else 0.88
	_invuln_timer = maxf(_invuln_timer, DASH_DURATION + 0.1)
	var dir := signf(move_x) if absf(move_x) > 0.1 else facing
	facing = dir
	velocity.x = dir * DASH_SPEED
	velocity.y = minf(velocity.y, -40.0)
	_visual.scale = Vector2(1.22, 0.84)
	AudioEngine.play_synth("dash", 0.9, 1.1, -5.0)
	Juice.add_shake(0.18)
	_rumble_seat(0.35, 0.25, 0.14)
	Juice.spawn_burst(get_parent(), global_position + Vector2(-dir * 26.0, 14.0), Color(0.0, 0.95, 1.0), 12, 220.0, 80.0, 5.0)


func _pick_wheelie_parry_dir(origin: Vector2) -> Vector2:
	var fallback := Vector2(facing, -0.18).normalized()
	var cone_ref := Vector2(facing, -0.22).normalized()
	var min_dot := cos(deg_to_rad(40.0))
	var best_dir := fallback
	var best_score := -INF
	for sock in get_tree().get_nodes_in_group("power_sockets"):
		if not (sock is Node2D) or not is_instance_valid(sock):
			continue
		if sock.has_method("is_socket_powered") and bool(sock.call("is_socket_powered")):
			continue
		var rel: Vector2 = (sock as Node2D).global_position - origin
		var dist := rel.length()
		if dist < 24.0 or dist > 440.0:
			continue
		var ndir := rel / dist
		var d := cone_ref.dot(ndir)
		if d >= min_dot and d > best_score:
			best_score = d
			best_dir = ndir
	return best_dir


func _check_dash_ram() -> void:
	for body in _dash_area.get_overlapping_bodies():
		if body.has_method("take_damage") and not _rammed_ids.has(body.get_instance_id()):
			_rammed_ids[body.get_instance_id()] = true
			if body.has_method("set_last_attacker"):
				body.set_last_attacker(player_id)
			body.take_damage(36.0, Vector2(facing * 420.0, -260.0), "dash")
			Juice.hitstop(0.04, 0.08)
			Juice.add_shake(0.32)
			_rumble_seat(0.5, 0.75, 0.16)
			Juice.spawn_floating_text(get_parent(), body.global_position + Vector2(0, -35), "WHEELIE RAM!", Color(0.0, 0.95, 1.0), 15)
			if GameData.has_upgrade("vampiric_spokes"):
				heal(10)
	for banana in get_tree().get_nodes_in_group("enemy_bananas"):
		if banana is Node2D:
			try_wheelie_parry(banana)


# Physics can report contact before the dash scan. Resolve either path once,
# and never grant a parry on an impact already queued for deletion.
func try_wheelie_parry(banana: Node2D) -> bool:
	if not is_dashing or not is_instance_valid(banana) or banana.is_queued_for_deletion():
		return false
	if banana.get("parried") or not banana.get("allow_graze"):
		return false
	var pos := banana.global_position
	if pos.distance_to(global_position) > 34.0 or not banana.has_method("deflect_by_player"):
		return false
	if banana.has_method("set_last_attacker"):
		banana.set_last_attacker(player_id)
	var direction := _pick_wheelie_parry_dir(pos)
	if banana.has_method("deflect_with_reward"):
		banana.deflect_with_reward(direction, "WHEELIE PARRY! +100", 100)
	else:
		banana.deflect_by_player(direction)
	jet_fuel = minf(max_jet_fuel, jet_fuel + 20.0)
	_dash_cooldown = maxf(0.0, _dash_cooldown - 0.35)
	_rumble_seat(0.4, 0.55, 0.14)
	Juice.spawn_burst(get_parent(), pos, Color(0.0, 0.96, 1.0), 10, 210.0, 110.0, 4.5)
	return true


func _on_landed() -> void:
	_visual.scale = Vector2(1.2, 0.82)
	if is_slamming:
		is_slamming = false
		Juice.add_shake(0.55)
		_rumble_seat(0.6, 0.9, 0.22)
		Juice.spawn_shockwave(get_parent(), global_position + Vector2(0, 24), 165.0, Color(0.85, 0.4, 1.0))
		AudioEngine.play_synth("explosion", 0.9, 1.1, -5.0)
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy) and enemy.global_position.distance_to(global_position) <= 170.0 and enemy.has_method("take_damage"):
				var rel: Vector2 = enemy.global_position - global_position
				var push_dir: Vector2 = rel.normalized() if rel.length_squared() > 0.0001 else Vector2(facing, 0.0)
				if enemy.has_method("set_last_attacker"):
					enemy.set_last_attacker(player_id)
				enemy.take_damage(42.0, push_dir * 380.0 + Vector2(0, -240.0), "slam")
	else:
		Juice.spawn_burst(get_parent(), global_position + Vector2(0, 28), Color(0.85, 0.78, 0.6), 5, 95.0, 240.0, 3.5)


func _update_aim_and_fire(inp: Dictionary) -> void:
	var r_stick: Vector2 = inp["aim_vec"]
	var pad_fire := bool(inp["fire_held"])
	if player_id == 1:
		var fire2 := false
		if r_stick != Vector2.ZERO:
			aim_dir = r_stick.normalized()
			if absf(aim_dir.x) > 0.12:
				facing = signf(aim_dir.x)
			fire2 = true
		elif pad_fire or bool(inp["kb_fire"]):
			aim_dir = Vector2(facing, 0.0)
			fire2 = true
		else:
			aim_dir = Vector2(facing, 0.0)
		if fire2 and GameData.aim_assist:
			aim_dir = _apply_aim_assist(aim_dir)
		if fire2 and _fire_cooldown <= 0.0:
			_fire_weapon()
		return

	# 1) Twin-stick Right Stick 360° aiming + RT fire (assigned Seat 0 controller!)
	var k_aim := Vector2(
		Input.get_axis("shoot_left", "shoot_right"),
		Input.get_axis("shoot_up", "shoot_down")
	)
	var wants_fire := false
	var apply_assist := false

	if r_stick != Vector2.ZERO:
		_using_mouse_aim = false
		aim_dir = r_stick.normalized()
		if absf(aim_dir.x) > 0.12:
			facing = signf(aim_dir.x)
		wants_fire = true
		apply_assist = true
	elif pad_fire:
		_using_mouse_aim = false
		aim_dir = Vector2(facing, 0.0)
		wants_fire = true
		apply_assist = true
	elif k_aim.length_squared() > 0.1:
		_using_mouse_aim = false
		aim_dir = k_aim.normalized()
		if absf(k_aim.x) > 0.1:
			facing = signf(k_aim.x)
		wants_fire = true
		apply_assist = true
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_using_mouse_aim = true
		var m_pos := get_global_mouse_position()
		var delta_m := m_pos - (global_position + Vector2(0, -10))
		if delta_m.length_squared() > 4.0:
			aim_dir = delta_m.normalized()
			facing = 1.0 if aim_dir.x >= 0.0 else -1.0
		wants_fire = true
	elif _using_mouse_aim and not GameData.using_gamepad:
		var m_pos := get_global_mouse_position()
		var delta_m := m_pos - (global_position + Vector2(0, -10))
		if delta_m.length_squared() > 4.0:
			aim_dir = delta_m.normalized()
			facing = 1.0 if aim_dir.x >= 0.0 else -1.0
	else:
		aim_dir = Vector2(facing, 0.0)

	# Optional gentle Aim Assist (±12°) for Gamepad & 8-way Arrow Keys
	if wants_fire and apply_assist and GameData.aim_assist:
		aim_dir = _apply_aim_assist(aim_dir)

	if wants_fire and _fire_cooldown <= 0.0:
		_fire_weapon()


func _apply_aim_assist(raw_dir: Vector2) -> Vector2:
	var origin := global_position + Vector2(0, -10)
	var best_dir := raw_dir
	var best_score := cos(deg_to_rad(12.0))
	var banana_min_dot := cos(deg_to_rad(15.0))
	for banana in get_tree().get_nodes_in_group("enemy_bananas"):
		if not (banana is Node2D) or not is_instance_valid(banana):
			continue
		if bool(banana.get("parried")) or not bool(banana.get("allow_graze")):
			continue
		var rel_b: Vector2 = (banana as Node2D).global_position - origin
		var dist_b := rel_b.length()
		if dist_b < 24.0 or dist_b > 460.0:
			continue
		var ndir_b := rel_b / dist_b
		var d_b := raw_dir.dot(ndir_b)
		if d_b >= banana_min_dot and d_b + 0.015 > best_score:
			best_score = d_b + 0.015
			best_dir = ndir_b
	for target in get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("damageable_props"):
		if not (target is Node2D) or not is_instance_valid(target):
			continue
		if target.is_in_group("damageable_props"):
			var pk := str(target.get("prop_kind"))
			if pk == "sign" or pk == "terminal":
				continue
		var rel: Vector2 = (target as Node2D).global_position - origin
		var dist := rel.length()
		if dist < 24.0 or dist > 620.0:
			continue
		var ndir := rel / dist
		var d := raw_dir.dot(ndir)
		if d > best_score:
			best_score = d
			best_dir = ndir
	if GameData.active_weapon == "lasergun":
		for sock in get_tree().get_nodes_in_group("power_sockets"):
			if not (sock is Node2D) or not is_instance_valid(sock):
				continue
			if sock.has_method("is_socket_powered") and bool(sock.call("is_socket_powered")):
				continue
			var rel_s: Vector2 = (sock as Node2D).global_position - origin
			var dist_s := rel_s.length()
			if dist_s < 24.0 or dist_s > 720.0:
				continue
			var ndir_s := rel_s / dist_s
			var d_s := raw_dir.dot(ndir_s)
			if d_s > best_score:
				best_score = d_s
				best_dir = ndir_s
	return best_dir


func _fire_weapon() -> void:
	var wid := GameData.active_weapon
	var wdef: Dictionary = GameData.WEAPONS[wid]
	var wstate: Dictionary = GameData.weapons[wid]

	# Auto-fallback to Pistol if special weapon runs dry
	if not wdef["infinite"] and int(wstate["ammo"]) <= 0:
		GameData.select_weapon("pistol")
		wid = "pistol"
		wdef = GameData.WEAPONS[wid]
		wstate = GameData.weapons[wid]

	if not wdef["infinite"]:
		wstate["ammo"] = maxi(0, int(wstate["ammo"]) - 1)
		GameData.stats_changed.emit()

	var cd: float = float(wdef["cooldown"])
	var dmg: float = float(wdef["damage"])
	if GameData.has_upgrade("overclock"):
		cd *= 0.78
		dmg *= 1.2
	_fire_cooldown = cd
	_muzzle_anim_timer = 0.14

	var muzzle_pos := global_position + Vector2(facing * 26.0, -12.0) + aim_dir * 10.0

	if wdef["is_beam"]:
		_fire_laser_beam(muzzle_pos, dmg, wdef["color"])
	else:
		var pellets: int = int(wdef["pellets"])
		var spread: float = float(wdef["spread"])
		var bounces := 1 if GameData.has_upgrade("ricochet") else 0
		for i in range(pellets):
			var angle_off := 0.0
			if pellets > 1:
				angle_off = lerpf(-spread, spread, float(i) / float(pellets - 1)) + _rng.randf_range(-0.04, 0.04)
			else:
				angle_off = _rng.randf_range(-spread, spread)
			var shot_dir := aim_dir.rotated(angle_off)
			var b := Area2D.new()
			b.set_script(_bullet_script)
			b.global_position = muzzle_pos
			b.set("direction", shot_dir)
			b.set("speed", float(wdef["speed"]))
			b.set("damage", dmg)
			b.set("bullet_color", wdef["color"])
			b.set("weapon_id", wid)
			b.set("knockback", 260.0 if wid == "shotgun" else 130.0)
			b.set("bounces_left", bounces)
			b.set("owner_player_id", player_id)
			get_parent().add_child(b)
		Juice.spawn_shell_casing(get_parent(), global_position + Vector2(facing * 12.0, -14.0), facing)

	# Wheelchair recoil propulsion! (Shotgun rocket-jump & Minigun reverse-kite!)
	var recoil_force: float = float(wdef["recoil"])
	if is_on_floor() and _is_braking:
		recoil_force *= 0.2
	velocity -= aim_dir * recoil_force
	if wid == "shotgun" and not is_on_floor() and aim_dir.y > 0.45:
		velocity.y = minf(velocity.y, -320.0) # Extra juicy Shotgun rocket-jump boost!

	AudioEngine.play_weapon_fire(wid)
	Juice.add_shake(float(wdef["shake"]))
	match wid:
		"pistol": _rumble_seat(0.15, 0.08, 0.06)
		"shotgun": _rumble_seat(0.45, 0.7, 0.14)
		"minigun": _rumble_seat(0.25, 0.18, 0.05)
		"lasergun": _rumble_seat(0.55, 0.35, 0.11)
	Juice.spawn_burst(get_parent(), muzzle_pos, wdef["color"], 5, 160.0, 60.0, 4.0)
	weapon_fired.emit(wid)


func _fire_laser_beam(origin: Vector2, damage: float, col: Color) -> void:
	var max_len := 760.0
	var end_pt := origin + aim_dir * max_len

	# Stop beam at solid world walls
	var space := get_world_2d().direct_space_state
	var wall_q := PhysicsRayQueryParameters2D.create(origin, end_pt, 1)
	var wall_hit := space.intersect_ray(wall_q)
	if not wall_hit.is_empty():
		end_pt = wall_hit["position"]

	# Pierce EVERY enemy & prop along the beam segment!
	var beam_vec := end_pt - origin
	var beam_len := beam_vec.length()
	var beam_n := beam_vec.normalized() if beam_len > 1.0 else aim_dir

	for target in get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("damageable_props") + get_tree().get_nodes_in_group("power_sockets"):
		if not is_instance_valid(target) or not target.has_method("take_damage"):
			continue
		var rel: Vector2 = target.global_position - origin
		var proj := rel.dot(beam_n)
		if proj >= -20.0 and proj <= beam_len + 25.0:
			var closest := origin + beam_n * clampf(proj, 0.0, beam_len)
			var hit_r := 52.0 if target.is_in_group("boss") else 36.0
			if target.global_position.distance_to(closest) <= hit_r:
				if target.has_method("set_last_attacker"):
					target.set_last_attacker(player_id)
				target.take_damage(damage, beam_n * 190.0, "lasergun")
				Juice.spawn_burst(get_parent(), target.global_position, col, 10, 220.0, 120.0, 4.5)

	for banana in get_tree().get_nodes_in_group("enemy_bananas"):
		if not is_instance_valid(banana) or bool(banana.get("parried")) or not banana.has_method("deflect_by_player"):
			continue
		var rel_b: Vector2 = banana.global_position - origin
		var proj_b := rel_b.dot(beam_n)
		if proj_b >= -20.0 and proj_b <= beam_len + 25.0:
			var closest_b := origin + beam_n * clampf(proj_b, 0.0, beam_len)
			if banana.global_position.distance_to(closest_b) <= 26.0:
				if banana.has_method("set_last_attacker"):
					banana.set_last_attacker(player_id)
				banana.deflect_by_player(beam_n)
				Juice.spawn_burst(get_parent(), banana.global_position, col, 8, 180.0, 120.0, 4.0)

	var beam := Node2D.new()
	beam.set_script(_laser_script)
	get_parent().add_child(beam)
	beam.setup(origin, end_pt, col)


func on_air_kill_refuel() -> void:
	if not is_on_floor():
		jet_fuel = minf(max_jet_fuel, jet_fuel + max_jet_fuel * 0.30)


func get_dash_cooldown() -> float:
	return _dash_cooldown


func heal(amount: int) -> void:
	_set_hp(mini(GameData.max_health, _get_hp() + amount))
	AudioEngine.play_health_up()
	Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -45), "+%d HP" % amount, Color(0.25, 1.0, 0.35), 16)
	Juice.spawn_burst(get_parent(), global_position, Color(0.25, 1.0, 0.35), 14, 180.0, -80.0, 5.0)


func take_damage(amount: int, knock: Vector2 = Vector2.ZERO) -> void:
	if _invuln_timer > 0.0 or is_dashing or is_downed:
		return
	_set_hp(maxi(0, _get_hp() - amount))
	_invuln_timer = 0.85
	_flash_timer = 0.16
	velocity += knock
	AudioEngine.play_hero_hit(false)
	Juice.add_shake(0.45)
	_rumble_seat(0.55, 0.85, 0.22)
	Juice.hitstop(0.05, 0.08)
	Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -42), "-%d" % amount, Color(1.0, 0.25, 0.25), 18)

	if _get_hp() <= 0:
		# In Local 2P Co-Op, go into Revivable Downed state if partner is still standing!
		if GameData.coop_mode:
			var partner_alive := false
			for p in get_tree().get_nodes_in_group("player"):
				if p != self and not p.get("is_downed"):
					partner_alive = true
					break
			if partner_alive:
				is_downed = true
				_revive_progress = 0.0
				Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -64), "DOWNED! ROLL OVER TO REVIVE!", Color(1.0, 0.3, 0.3), 18)
				return

		GameData.lives -= 1
		if GameData.lives <= 0:
			_set_hp(0)
			player_died.emit()
		else:
			for p in get_tree().get_nodes_in_group("player"):
				if is_instance_valid(p) and p.has_method("revive_full"):
					p.set("is_downed", false)
					p.set("_revive_progress", 0.0)
					p.set("_invuln_timer", 1.6)
					p.set("jet_fuel", float(p.get("max_jet_fuel")))
					p.set("is_slamming", false)
					p.set("is_dashing", false)
					p.set("velocity", Vector2.ZERO)
					p.set("_jump_buffer", 0.0)
					p.set("_dash_buffer", 0.0)
					p.set("_p2_jump_prev", false)
					p.set("_p2_dash_prev", false)
			GameData.health = GameData.max_health
			GameData.p2_health = GameData.max_health
			Juice.spawn_shockwave(get_parent(), global_position, 150.0, Color(1.0, 0.85, 0.1))
			Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -64), "EXTRA LIFE!", Color(1.0, 0.9, 0.2), 20)
	GameData.stats_changed.emit()


func _spawn_afterimage(delta: float) -> void:
	_afterimage_timer -= delta
	if _afterimage_timer > 0.0:
		return
	_afterimage_timer = 0.035
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.texture
	ghost.region_enabled = true
	ghost.region_rect = _sprite.region_rect
	ghost.global_position = global_position
	ghost.rotation = _visual.rotation
	ghost.modulate = Color(0.0, 0.95, 1.0, 0.55)
	ghost.z_index = 18
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tw.tween_callback(ghost.queue_free)


func _update_visuals(delta: float, move_x: float) -> void:
	# Smoothly return squash-and-stretch to 1,1
	_visual.scale = _visual.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))

	# Wheelchair wheelie / acceleration tilt!
	var target_rot := 0.0
	if is_dashing:
		target_rot = -facing * 0.34
	elif is_jetpacking:
		target_rot = clampf(velocity.x / 1100.0, -0.25, 0.25)
	elif absf(move_x) > 0.1 and is_on_floor():
		target_rot = -signf(move_x) * 0.11 # Subtle wheelie lean!
	_visual.rotation = lerpf(_visual.rotation, target_rot, minf(1.0, delta * 12.0))

	# Sprite frame selection (0..2 = Right, 3..5 = Left — fixing the 2000 snap-right bug!)
	var base_frame := 0 if facing >= 0.0 else 3
	var anim_off := 0
	if _muzzle_anim_timer > 0.07:
		anim_off = 1
	elif _muzzle_anim_timer > 0.0:
		anim_off = 2
	_sprite.region_rect = Rect2(0, (base_frame + anim_off) * 71, 72, 71)

	# Position jetpack exhaust cleanly behind wheelchair
	_jet_particles.position = Vector2(-facing * 31.0, 8.0)
	_jet_particles.emitting = is_jetpacking or is_dashing

	# Hit flash & invulnerability blink
	var flashing := GameData.hit_flash and _flash_timer > 0.0
	_shader_mat.set_shader_parameter("flash_amount", 1.0 if flashing else 0.0)
	if not GameData.hit_flash and _invuln_timer > 0.0:
		_sprite.modulate.a = 0.72
	elif _invuln_timer > 0.0 and not is_dashing:
		_sprite.modulate.a = 0.45 if int(_invuln_timer * 20.0) % 2 == 0 else 1.0
	else:
		_sprite.modulate.a = 1.0
