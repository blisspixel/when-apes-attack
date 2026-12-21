extends Node2D

## Act 1 Recoverable Normal Encounter — "Crash-Site Plasma Vent & Ape Ambush" (x = 280..860)
## Teaches Jetpack Hover (x = 340..540) and Wheelie Dash (x = 580..820) naturally along
## Act 1's ordinary planned ground path with:
##   - Visible cycling anticipation cues + physics-derived Hover Preview Arc & Wheelie Preview Lane
##   - 100% recoverable solid-ground non-lethal feedback (no pitfalls, no softlocks)
##   - Passive read-only EncounterTelemetry observer (never alters physics or awards shortcuts)

const PLAYER_SCRIPT := preload("res://scripts/entities/player.gd")

const CLEARING_MIN_X := 280.0
const CLEARING_MAX_X := 860.0

# Hover Beat: Cycling Crash-Site Plasma Vent (x = 340..540)
const VENT_START_X := 340.0
const VENT_END_X := 540.0
const VENT_HAZARD_HEIGHT := 68.0
const VENT_CYCLE_LEN := 3.0
const VENT_TELEGRAPH_END := 1.15
const VENT_ACTIVE_END := 2.35
const HOVER_TAKEOFF_X := 312.0
const HOVER_PREVIEW_HOLD_SEC := 0.45
const SIM_DT := 1.0 / 60.0
const PLAYER_FOOT_OFFSET_Y := 33.0 # player.gd col.position.y (4) + half height (29)

# Wheelie Beat: Cycling Banana-Shock Barrier Lane (x = 580..820)
const WHEELIE_MIN_X := 580.0
const WHEELIE_MAX_X := 820.0
const BARRIER_X := 700.0
const BARRIER_HEIGHT := 82.0
const BARRIER_CYCLE_LEN := 3.2
const BARRIER_TELEGRAPH_END := 1.2
const BARRIER_ACTIVE_END := 2.5

var ground_y: float = 420.0
var gravity_scale: float = 1.0

# Cycling encounter state
var _vent_t: float = 0.0
var _barrier_t: float = 0.0
var _barrier_breached_timer: float = 0.0
var _vent_nudge_cd: Dictionary = {} # player instance_id -> cooldown sec
var _barrier_nudge_cd: Dictionary = {}

# Physics-derived preview geometry (computed directly from player.gd constants!)
var preview_hover_points: PackedVector2Array = PackedVector2Array()
var preview_hover_apex: Vector2 = Vector2.ZERO
var preview_hover_apex_y: float = 0.0
var preview_hover_clearance_px: float = 0.0
var preview_hover_span_px: float = 0.0
var preview_dash_dx: float = 0.0
var preview_dash_start_x: float = 622.0
var preview_dash_end_x: float = 777.4

# Passive EncounterTelemetry (read-only observations — never alters gameplay!)
var hover_anticipation_cue_visible: bool = false
var hover_telegraph_observed: bool = false
var hover_first_intentional_use: bool = false
var hover_recovery: bool = false
var hover_intentional_repeat: bool = false
var hover_post_repeat_controlled: bool = false
var actual_hover_apex_y: float = -1.0
var actual_hover_clearance_px: float = 0.0
var hover_apex_error_px: float = -1.0
var hover_attempts: Array[Dictionary] = []

var wheelie_anticipation_cue_visible: bool = false
var wheelie_telegraph_observed: bool = false
var wheelie_first_intentional_use: bool = false
var wheelie_recovery: bool = false
var wheelie_intentional_repeat: bool = false
var wheelie_post_repeat_controlled: bool = false
var actual_dash_dx: float = -1.0
var dash_dx_error_px: float = -1.0
var wheelie_attempts: Array[Dictionary] = []

# Internal passive observer tracking
var _hover_stage: int = 0
var _in_hover_attempt: bool = false
var _hover_start_x: float = 0.0
var _hover_min_y: float = 9999.0
var _hover_fuel_start: float = 100.0
var _hover_min_fuel: float = 100.0
var _hover_jet_ticks: int = 0
var _hover_time: float = 0.0
var _hover_in_zone: bool = false
var _last_grounded_fuel: float = 100.0

var _wheelie_stage: int = 0
var _was_dashing: bool = false
var _in_dash_attempt: bool = false
var _dash_start_x: float = 0.0
var _dash_time: float = 0.0
var _dash_in_zone: bool = false
var _dash_breached_barrier: bool = false
var _prev_player_x: float = 120.0
var _prev_player_initialized: bool = false


func _ready() -> void:
	z_index = 8
	# Observe strictly AFTER player.gd._physics_process() completes move_and_slide()
	process_physics_priority = 20
	_compute_physics_previews()


func _compute_physics_previews() -> void:
	var resting_y := ground_y - PLAYER_FOOT_OFFSET_Y
	var jump_v: float = float(PLAYER_SCRIPT.JUMP_VELOCITY)
	var base_g: float = float(PLAYER_SCRIPT.BASE_GRAVITY)
	var jet_thrust: float = float(PLAYER_SCRIPT.JETPACK_THRUST)
	var base_spd: float = float(PLAYER_SCRIPT.BASE_SPEED)
	var dash_spd: float = float(PLAYER_SCRIPT.DASH_SPEED)
	var dash_dur: float = float(PLAYER_SCRIPT.DASH_DURATION)
	var apex_band: float = float(PLAYER_SCRIPT.APEX_VEL_BAND)
	var apex_grav: float = float(PLAYER_SCRIPT.APEX_GRAV_MULT)
	var apex_accel: float = float(PLAYER_SCRIPT.APEX_ACCEL_MULT)

	# 1) Exact Wheelie Preview Lane derived from player.gd DASH_SPEED * DASH_DURATION
	preview_dash_dx = dash_spd * dash_dur
	preview_dash_start_x = BARRIER_X - preview_dash_dx * 0.5
	preview_dash_end_x = BARRIER_X + preview_dash_dx * 0.5

	# 2) Exact Hover Preview Arc integrated using player.gd's discrete 60Hz jump+jetpack+apex physics
	preview_hover_points.clear()
	var pos := Vector2(HOVER_TAKEOFF_X, resting_y)
	var vel := Vector2(base_spd * 0.85, 0.0)
	var fuel := 100.0
	var hold_ticks := int(round(HOVER_PREVIEW_HOLD_SEC / SIM_DT))
	var min_y := resting_y
	var apex_pt := pos

	preview_hover_points.append(pos)
	for tick in range(240):
		var holding := tick < hold_ticks
		if tick == 0:
			vel.x = move_toward(vel.x, base_spd, 2200.0 * SIM_DT)
			vel.y = jump_v * sqrt(gravity_scale)
			vel.y += base_g * gravity_scale * SIM_DT
		else:
			var jetting := holding and vel.y > -260.0 and fuel > 1.0
			var in_apex := not jetting and absf(vel.y) < apex_band
			var air_accel := 1350.0 * (apex_accel if in_apex else 1.0)
			if holding:
				vel.x = move_toward(vel.x, base_spd, air_accel * SIM_DT)
				if jetting:
					fuel = maxf(0.0, fuel - 68.0 * SIM_DT)
					vel.y -= jet_thrust * SIM_DT
					vel.y = maxf(vel.y, -330.0)
			else:
				vel.x = move_toward(vel.x, 0.0, 420.0 * SIM_DT)
			vel.y += base_g * gravity_scale * (apex_grav if in_apex else 1.0) * SIM_DT
		vel.y = minf(vel.y, 820.0)
		pos += vel * SIM_DT

		if pos.y < min_y:
			min_y = pos.y
			apex_pt = pos
		if tick > 4 and pos.y >= resting_y:
			pos.y = resting_y
			preview_hover_points.append(pos)
			break
		if tick % 2 == 0:
			preview_hover_points.append(pos)

	preview_hover_apex = apex_pt
	preview_hover_apex_y = min_y
	preview_hover_clearance_px = resting_y - min_y
	preview_hover_span_px = pos.x - HOVER_TAKEOFF_X


func get_vent_phase() -> String:
	if _vent_t < VENT_TELEGRAPH_END:
		return "telegraph"
	if _vent_t < VENT_ACTIVE_END:
		return "active"
	return "cooldown"


func get_barrier_phase() -> String:
	if _barrier_breached_timer > 0.0:
		return "breached"
	if _barrier_t < BARRIER_TELEGRAPH_END:
		return "telegraph"
	if _barrier_t < BARRIER_ACTIVE_END:
		return "active"
	return "cooldown"


func _physics_process(delta: float) -> void:
	_vent_t = fmod(_vent_t + delta, VENT_CYCLE_LEN)
	if _barrier_breached_timer > 0.0:
		_barrier_breached_timer = maxf(0.0, _barrier_breached_timer - delta)
		if _barrier_breached_timer <= 0.0:
			_barrier_t = 0.0 # Restart cleanly into telegraph after recovery!
	else:
		_barrier_t = fmod(_barrier_t + delta, BARRIER_CYCLE_LEN)

	for pid_key in _vent_nudge_cd.keys():
		_vent_nudge_cd[pid_key] = maxf(0.0, float(_vent_nudge_cd[pid_key]) - delta)
	for pid_key in _barrier_nudge_cd.keys():
		_barrier_nudge_cd[pid_key] = maxf(0.0, float(_barrier_nudge_cd[pid_key]) - delta)

	_process_encounter_hazards()
	_observe_primary_player_telemetry(delta)
	queue_redraw()


func _process_encounter_hazards() -> void:
	var vent_phase := get_vent_phase()
	var barrier_phase := get_barrier_phase()

	for n in get_tree().get_nodes_in_group("player"):
		if not (n is CharacterBody2D) or not is_instance_valid(n) or bool(n.get("is_downed")):
			continue
		var p := n as CharacterBody2D
		var pid := p.get_instance_id()
		var feet_y := p.global_position.y + PLAYER_FOOT_OFFSET_Y
		var dashing := bool(p.get("is_dashing"))

		# 1) Crash-Site Plasma Vent (recoverable, non-lethal ground sweep!)
		if vent_phase == "active" and not dashing:
			if p.global_position.x >= VENT_START_X + 6.0 and p.global_position.x <= VENT_END_X - 6.0:
				if feet_y > ground_y - VENT_HAZARD_HEIGHT + 6.0 and float(_vent_nudge_cd.get(pid, 0.0)) <= 0.0:
					_vent_nudge_cd[pid] = 0.65
					var push_dir := -1.0 if p.global_position.x < (VENT_START_X + VENT_END_X) * 0.5 else 1.0
					p.velocity = Vector2(push_dir * 245.0, -210.0)
					AudioEngine.play_synth("dash", 0.65, 0.85, -7.0)
					Juice.add_shake(0.15)
					Juice.spawn_burst(get_parent(), p.global_position + Vector2(0, 22), Color(1.0, 0.58, 0.12), 10, 180.0, 220.0, 4.5)
					Juice.spawn_floating_text(get_parent(), p.global_position + Vector2(0, -48), "PLASMA VENT! HOLD SPACE TO HOVER!", Color(1.0, 0.78, 0.2), 14)

		# 2) Banana-Shock Barrier (Wheelie Dash passes cleanly with i-frames; walking into it gives recoverable bump!)
		if barrier_phase == "active":
			if absf(p.global_position.x - BARRIER_X) <= 36.0 and feet_y > ground_y - BARRIER_HEIGHT:
				if dashing:
					# Clean Wheelie Dash breach!
					_barrier_breached_timer = 1.6
					_dash_breached_barrier = true
					AudioEngine.play_synth("unlock", 1.05, 1.2, -6.0)
					Juice.add_shake(0.22)
					Juice.spawn_shockwave(get_parent(), Vector2(BARRIER_X, ground_y - 42.0), 110.0, Color(0.0, 0.96, 1.0))
					Juice.spawn_burst(get_parent(), Vector2(BARRIER_X, ground_y - 42.0), Color(0.0, 0.96, 1.0), 14, 240.0, 160.0, 5.0)
					Juice.spawn_floating_text(get_parent(), Vector2(BARRIER_X, ground_y - 96.0), "WHEELIE BREACH!", Color(0.0, 0.96, 1.0), 16)
				elif float(_barrier_nudge_cd.get(pid, 0.0)) <= 0.0:
					_barrier_nudge_cd[pid] = 0.55
					var push_dir := -1.0 if p.global_position.x <= BARRIER_X else 1.0
					p.velocity = Vector2(push_dir * 255.0, -110.0)
					AudioEngine.play_synth("punch", 0.8, 1.0, -8.0)
					Juice.add_shake(0.14)
					Juice.spawn_burst(get_parent(), Vector2(BARRIER_X, p.global_position.y), Color(1.0, 0.88, 0.15), 9, 170.0, 200.0, 4.0)
					Juice.spawn_floating_text(get_parent(), p.global_position + Vector2(0, -48), "SHOCK BARRIER! TAP SHIFT TO WHEELIE!", Color(1.0, 0.9, 0.2), 14)


func _observe_primary_player_telemetry(delta: float) -> void:
	var p: CharacterBody2D = null
	for n in get_tree().get_nodes_in_group("player"):
		if n is CharacterBody2D and is_instance_valid(n) and int(n.get("player_id")) == 0:
			p = n as CharacterBody2D
			break
	if p == null:
		return

	var px := p.global_position.x
	var py := p.global_position.y
	var on_floor := p.is_on_floor()
	var jetpacking := bool(p.get("is_jetpacking"))
	var dashing := bool(p.get("is_dashing"))
	var downed := bool(p.get("is_downed"))
	var fuel := float(p.get("jet_fuel"))
	var max_fuel := float(p.get("max_jet_fuel"))
	var dash_cd := float(p.call("get_dash_cooldown")) if p.has_method("get_dash_cooldown") else float(p.get("_dash_cooldown"))
	var resting_y := ground_y - PLAYER_FOOT_OFFSET_Y

	if not _prev_player_initialized:
		_prev_player_x = px
		_prev_player_initialized = true

	# Anticipation cue visibility observation (player within viewport reach of the clearing)
	if visible and absf(px - (VENT_START_X + VENT_END_X) * 0.5) <= 680.0:
		hover_anticipation_cue_visible = true
		if get_vent_phase() == "telegraph":
			hover_telegraph_observed = true
	if visible and absf(px - BARRIER_X) <= 680.0:
		wheelie_anticipation_cue_visible = true
		if get_barrier_phase() == "telegraph":
			wheelie_telegraph_observed = true

	if on_floor:
		_last_grounded_fuel = fuel

	# --- Passive Hover Observation ---
	if not on_floor and jetpacking and not _in_hover_attempt:
		_in_hover_attempt = true
		_hover_start_x = px
		_hover_min_y = py
		_hover_fuel_start = maxf(_last_grounded_fuel, fuel)
		_hover_min_fuel = fuel
		_hover_jet_ticks = 1
		_hover_time = delta
		_hover_in_zone = (px >= CLEARING_MIN_X - 40.0 and px <= WHEELIE_MIN_X + 90.0)
	elif _in_hover_attempt:
		_hover_min_y = minf(_hover_min_y, py)
		_hover_min_fuel = minf(_hover_min_fuel, fuel)
		_hover_time += delta
		if jetpacking:
			_hover_jet_ticks += 1
		if px >= CLEARING_MIN_X - 20.0 and px <= WHEELIE_MIN_X + 90.0:
			_hover_in_zone = true
		if on_floor:
			var clearance := resting_y - _hover_min_y
			var fuel_used := maxf(0.0, _hover_fuel_start - _hover_min_fuel)
			if _hover_in_zone and _hover_jet_ticks >= 3 and clearance >= 50.0 and fuel_used >= 5.0:
				var attempt := {
					"attempt": hover_attempts.size() + 1,
					"start_x": snappedf(_hover_start_x, 0.1),
					"end_x": snappedf(px, 0.1),
					"apex_y": snappedf(_hover_min_y, 0.1),
					"clearance_px": snappedf(clearance, 0.1),
					"fuel_used": snappedf(fuel_used, 0.1),
					"jet_ticks": _hover_jet_ticks,
					"duration_sec": snappedf(_hover_time, 0.001),
				}
				hover_attempts.append(attempt)
				if actual_hover_apex_y < 0.0:
					actual_hover_apex_y = _hover_min_y
					actual_hover_clearance_px = clearance
					hover_apex_error_px = absf(actual_hover_apex_y - preview_hover_apex_y)
				if _hover_stage == 0:
					hover_first_intentional_use = true
					_hover_stage = 1
				elif _hover_stage == 2:
					hover_intentional_repeat = true
					_hover_stage = 3
			_in_hover_attempt = false

	if on_floor and not jetpacking and not dashing and not downed and absf(p.velocity.y) < 1.0:
		if _hover_stage == 1 and fuel >= max_fuel * 0.90:
			hover_recovery = true
			_hover_stage = 2
		elif _hover_stage == 3 and absf(p.velocity.x) <= 360.0:
			hover_post_repeat_controlled = true
			_hover_stage = 4

	# --- Passive Wheelie Dash Observation ---
	if not _was_dashing and dashing:
		_in_dash_attempt = true
		_dash_start_x = _prev_player_x
		_dash_time = delta
		_dash_in_zone = (_prev_player_x >= 480.0 and _prev_player_x <= 900.0)
		_dash_breached_barrier = false
	elif _in_dash_attempt and dashing:
		_dash_time += delta
		if px >= 500.0 and px <= 880.0:
			_dash_in_zone = true
	elif _in_dash_attempt and not dashing:
		var dx := absf(px - _dash_start_x)
		if _dash_in_zone and dx >= 80.0:
			var w_attempt := {
				"attempt": wheelie_attempts.size() + 1,
				"start_x": snappedf(_dash_start_x, 0.1),
				"end_x": snappedf(px, 0.1),
				"actual_dx": snappedf(dx, 0.1),
				"duration_sec": snappedf(_dash_time, 0.001),
				"barrier_breached": _dash_breached_barrier,
			}
			wheelie_attempts.append(w_attempt)
			if actual_dash_dx < 0.0:
				actual_dash_dx = dx
				dash_dx_error_px = absf(actual_dash_dx - preview_dash_dx)
			if _wheelie_stage == 0:
				wheelie_first_intentional_use = true
				_wheelie_stage = 1
			elif _wheelie_stage == 2:
				wheelie_intentional_repeat = true
				_wheelie_stage = 3
		_in_dash_attempt = false

	if on_floor and not dashing and not downed:
		if _wheelie_stage == 1 and dash_cd <= 0.0001:
			wheelie_recovery = true
			_wheelie_stage = 2
		elif _wheelie_stage == 3 and absf(p.velocity.x) <= 360.0 and absf(p.velocity.y) < 1.0:
			wheelie_post_repeat_controlled = true
			_wheelie_stage = 4

	_was_dashing = dashing
	_prev_player_x = px


func get_telemetry_report() -> Dictionary:
	return {
		"clearing_range_x": [CLEARING_MIN_X, CLEARING_MAX_X],
		"hover": {
			"anticipation_cue_visible": hover_anticipation_cue_visible,
			"telegraph_observed": hover_telegraph_observed,
			"preview_hover_apex_y": snappedf(preview_hover_apex_y, 0.1),
			"preview_hover_clearance_px": snappedf(preview_hover_clearance_px, 0.1),
			"preview_hover_span_px": snappedf(preview_hover_span_px, 0.1),
			"actual_hover_apex_y": snappedf(actual_hover_apex_y, 0.1) if actual_hover_apex_y >= 0.0 else null,
			"actual_hover_clearance_px": snappedf(actual_hover_clearance_px, 0.1) if actual_hover_apex_y >= 0.0 else null,
			"hover_apex_error_px": snappedf(hover_apex_error_px, 0.1) if hover_apex_error_px >= 0.0 else null,
			"first_intentional_use": hover_first_intentional_use,
			"recovery": hover_recovery,
			"intentional_repeat": hover_intentional_repeat,
			"post_repeat_controlled_state": hover_post_repeat_controlled,
			"attempts": hover_attempts.duplicate(true),
		},
		"wheelie": {
			"anticipation_cue_visible": wheelie_anticipation_cue_visible,
			"telegraph_observed": wheelie_telegraph_observed,
			"preview_dash_dx": snappedf(preview_dash_dx, 0.1),
			"actual_dash_dx": snappedf(actual_dash_dx, 0.1) if actual_dash_dx >= 0.0 else null,
			"dash_dx_error_px": snappedf(dash_dx_error_px, 0.1) if dash_dx_error_px >= 0.0 else null,
			"first_intentional_use": wheelie_first_intentional_use,
			"recovery": wheelie_recovery,
			"intentional_repeat": wheelie_intentional_repeat,
			"post_repeat_controlled_state": wheelie_post_repeat_controlled,
			"attempts": wheelie_attempts.duplicate(true),
		},
	}


func _draw() -> void:
	var fnt := ThemeDB.fallback_font
	_draw_hover_vent(fnt)
	_draw_wheelie_barrier(fnt)


func _draw_hover_vent(fnt: Font) -> void:
	var phase := get_vent_phase()
	var vent_w := VENT_END_X - VENT_START_X
	var vent_cx := (VENT_START_X + VENT_END_X) * 0.5

	# Metallic crashed-pod thermal grate embedded on solid ground
	draw_rect(Rect2(VENT_START_X, ground_y - 10.0, vent_w, 14.0), Color(0.14, 0.16, 0.22))
	draw_rect(Rect2(VENT_START_X, ground_y - 10.0, vent_w, 14.0), Color.BLACK, false, 2.5)
	var gx := VENT_START_X + 12.0
	while gx < VENT_END_X - 8.0:
		draw_line(Vector2(gx, ground_y - 8.0), Vector2(gx, ground_y + 2.0), Color(0.32, 0.36, 0.48), 2.0)
		gx += 16.0

	# Cycling visual anticipation cue / plasma sweep
	if phase == "telegraph":
		var frac := clampf(_vent_t / VENT_TELEGRAPH_END, 0.0, 1.0)
		var pulse_col := Color(1.0, 0.65, 0.12).lerp(Color(0.0, 0.96, 1.0), frac)
		var glow_h := 10.0 + frac * 22.0
		draw_rect(Rect2(VENT_START_X + 4.0, ground_y - 10.0 - glow_h, vent_w - 8.0, glow_h), Color(pulse_col.r, pulse_col.g, pulse_col.b, 0.28 + frac * 0.32))
		# Countdown anticipation ring above vent center
		var ring_c := Vector2(vent_cx, ground_y - 54.0)
		draw_arc(ring_c, 18.0, 0.0, TAU, 24, Color(0.0, 0.0, 0.0, 0.6), 5.0)
		draw_arc(ring_c, 18.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 24, pulse_col, 3.5)
	elif phase == "active":
		var shimmer := 0.5 + 0.5 * sin(_vent_t * 28.0)
		var h := VENT_HAZARD_HEIGHT - 4.0 + shimmer * 6.0
		draw_rect(Rect2(VENT_START_X + 4.0, ground_y - h, vent_w - 8.0, h - 8.0), Color(1.0, 0.48, 0.08, 0.42))
		draw_rect(Rect2(VENT_START_X + 8.0, ground_y - h + 8.0, vent_w - 16.0, h - 18.0), Color(0.0, 0.96, 1.0, 0.28 + shimmer * 0.2))
		draw_line(Vector2(VENT_START_X + 4.0, ground_y - h), Vector2(VENT_END_X - 4.0, ground_y - h), Color(1.0, 0.92, 0.3, 0.9), 3.0)
	else:
		# Cooldown vents hissing softly on solid ground
		draw_rect(Rect2(VENT_START_X + 8.0, ground_y - 14.0, vent_w - 16.0, 5.0), Color(0.35, 0.5, 0.65, 0.35))

	# Dashed cyan Hover Preview Arc computed directly from player.gd physics constants!
	var arc_alpha := 0.92 if phase == "telegraph" else 0.58
	var arc_col := Color(0.0, 0.96, 1.0, arc_alpha)
	for i in range(0, preview_hover_points.size() - 1, 2):
		draw_line(preview_hover_points[i], preview_hover_points[i + 1], arc_col, 2.5, true)
	# Takeoff marker & Apex indicator
	draw_circle(Vector2(HOVER_TAKEOFF_X, ground_y - PLAYER_FOOT_OFFSET_Y), 5.0, arc_col)
	draw_arc(preview_hover_apex, 7.0, 0.0, TAU, 16, Color(1.0, 0.95, 0.25, arc_alpha), 2.0)
	draw_string(fnt, preview_hover_apex + Vector2(-34.0, -12.0), "APEX +%dpx" % int(round(preview_hover_clearance_px)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.0, 0.96, 1.0, arc_alpha))

	# World sign above Hover Beat
	var sign_pos := Vector2(VENT_START_X + 4.0, 278.0)
	draw_rect(Rect2(sign_pos, Vector2(218.0, 22.0)), Color(0.05, 0.08, 0.14, 0.86))
	draw_rect(Rect2(sign_pos, Vector2(218.0, 22.0)), Color(0.0, 0.96, 1.0), false, 2.0)
	draw_string(fnt, sign_pos + Vector2(8.0, 15.0), "HOLD [SPACE / A]: JETPACK HOVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.98, 1.0))


func _draw_wheelie_barrier(fnt: Font) -> void:
	var phase := get_barrier_phase()
	var lane_y := ground_y - 26.0

	# Horizontal cyan Wheelie Preview Lane (exact length = DASH_SPEED * DASH_DURATION = ~155px)
	var lane_alpha := 0.94 if (phase == "telegraph" or phase == "active") else 0.55
	var lane_col := Color(0.0, 0.96, 1.0, lane_alpha)
	var sx := preview_dash_start_x
	var ex := preview_dash_end_x
	# Dashed horizontal preview bar
	var cx := sx
	while cx < ex - 6.0:
		var seg_end := minf(cx + 12.0, ex)
		draw_line(Vector2(cx, lane_y), Vector2(seg_end, lane_y), lane_col, 3.0)
		cx += 18.0
	# Start & End vertical range brackets
	draw_line(Vector2(sx, lane_y - 12.0), Vector2(sx, lane_y + 12.0), lane_col, 2.5)
	draw_line(Vector2(ex, lane_y - 12.0), Vector2(ex, lane_y + 12.0), lane_col, 2.5)

	# Glowing directional chevrons along the lane
	var chev_shift := fposmod(_barrier_t * 90.0, 28.0)
	var chx := sx + 10.0 + chev_shift
	var chev_col := Color(1.0, 0.85, 0.15, lane_alpha) if phase == "telegraph" else lane_col
	while chx < ex - 10.0:
		draw_line(Vector2(chx - 6.0, lane_y - 7.0), Vector2(chx + 2.0, lane_y), chev_col, 2.5)
		draw_line(Vector2(chx - 6.0, lane_y + 7.0), Vector2(chx + 2.0, lane_y), chev_col, 2.5)
		chx += 28.0

	# Emitter base pylon on solid floor at BARRIER_X
	draw_rect(Rect2(BARRIER_X - 14.0, ground_y - 12.0, 28.0, 14.0), Color(0.18, 0.2, 0.28))
	draw_rect(Rect2(BARRIER_X - 14.0, ground_y - 12.0, 28.0, 14.0), Color.BLACK, false, 2.5)

	# Banana-Shock Barrier column
	if phase == "telegraph":
		var frac := clampf(_barrier_t / BARRIER_TELEGRAPH_END, 0.0, 1.0)
		var col := Color(1.0, 0.72, 0.1, 0.35 + frac * 0.45)
		draw_rect(Rect2(BARRIER_X - 6.0, ground_y - BARRIER_HEIGHT * frac, 12.0, BARRIER_HEIGHT * frac - 10.0), col)
		draw_circle(Vector2(BARRIER_X, ground_y - 14.0), 8.0 + frac * 5.0, col)
	elif phase == "active":
		var pulse := 0.5 + 0.5 * sin(_barrier_t * 26.0)
		draw_rect(Rect2(BARRIER_X - 11.0, ground_y - BARRIER_HEIGHT, 22.0, BARRIER_HEIGHT - 10.0), Color(1.0, 0.85, 0.12, 0.36 + pulse * 0.2))
		draw_rect(Rect2(BARRIER_X - 5.0, ground_y - BARRIER_HEIGHT, 10.0, BARRIER_HEIGHT - 10.0), Color(1.0, 0.96, 0.4, 0.85))
		draw_line(Vector2(BARRIER_X - 12.0, ground_y - BARRIER_HEIGHT), Vector2(BARRIER_X + 12.0, ground_y - BARRIER_HEIGHT), Color(0.0, 0.96, 1.0), 3.0)
	elif phase == "breached":
		draw_circle(Vector2(BARRIER_X, ground_y - 16.0), 10.0, Color(0.0, 0.96, 1.0, 0.4))

	# World sign above Wheelie Beat
	var wsign := Vector2(WHEELIE_MIN_X + 8.0, 294.0)
	draw_rect(Rect2(wsign, Vector2(232.0, 22.0)), Color(0.05, 0.08, 0.14, 0.86))
	draw_rect(Rect2(wsign, Vector2(232.0, 22.0)), Color(1.0, 0.88, 0.15), false, 2.0)
	draw_string(fnt, wsign + Vector2(8.0, 15.0), "TAP [SHIFT / LB]: WHEELIE DASH (%dpx)" % int(round(preview_dash_dx)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.95, 0.45))
