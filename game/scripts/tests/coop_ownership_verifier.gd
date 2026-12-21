extends Node

## Automated Couch Co-Op Controller Ownership & Pause Oracle (Issue #5).
## Exercises the real scene tree & input pipeline (Input.parse_input_event +
## Input.flush_buffered_events + real frames) using arbitrary synthetic device IDs
## (P1=4, P2=7, wrong-seat=9, replacement=11). Never calls gameplay movement,
## weapon cycling, or pause toggle methods directly.

const PAD_P1 := 4
const PAD_P2 := 7
const PAD_UNASSIGNED := 9
const PAD_REPLACEMENT := 11
const WATCHDOG_TIMEOUT_SEC := 15.0

var _results: Array[Dictionary] = []
var _failed: int = 0
var _elapsed: float = 0.0
var _finished: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if _finished:
		return
	_elapsed += delta
	if _elapsed >= WATCHDOG_TIMEOUT_SEC:
		_finished = true
		print("[COOP-VERIFY] FAIL watchdog_timeout: exceeded %.1fs" % WATCHDOG_TIMEOUT_SEC)
		get_tree().quit(2)


func run(main_node: Node) -> void:
	print("[COOP-VERIFY] Starting Issue #5 couch co-op ownership & pause oracle...")
	var receipt_path := _parse_receipt_path()

	# 0. Setup synthetic non-0/1 device IDs on SeatInput
	SeatInput.unassign_seat(0)
	SeatInput.unassign_seat(1)
	var ok_p1 := SeatInput.assign_seat_device(0, PAD_P1)
	var ok_p2 := SeatInput.assign_seat_device(1, PAD_P2)
	_record(
		"synthetic_seat_assignment",
		ok_p1 and ok_p2
		and SeatInput.get_seat_device(0) == PAD_P1
		and SeatInput.get_seat_device(1) == PAD_P2
		and SeatInput.get_device_seat(PAD_P1) == 0
		and SeatInput.get_device_seat(PAD_P2) == 1
		and SeatInput.get_device_seat(PAD_UNASSIGNED) == -1
		and SeatInput.get_device_seat(PAD_REPLACEMENT) == -1,
		"P1=Pad#%d, P2=Pad#%d, wrong=Pad#%d, replacement=Pad#%d" % [PAD_P1, PAD_P2, PAD_UNASSIGNED, PAD_REPLACEMENT]
	)

	# 1. Start from actual Title Menu -> navigate & activate 2P COUCH CO-OP via Pad 4
	await _step_process(4)
	if get_viewport().gui_get_focus_owner() == main_node.get("_continue_btn"):
		_tap_joy_button(PAD_P1, JOY_BUTTON_DPAD_DOWN)
		await _step_process(2)
	var focus0 := get_viewport().gui_get_focus_owner()
	_record(
		"title_menu_initial_focus",
		focus0 != null and focus0.name == "CampaignStartBtn",
		"focus=%s" % (focus0.name if focus0 != null else "null")
	)

	_tap_joy_button(PAD_P1, JOY_BUTTON_DPAD_RIGHT)
	await _step_process(2)
	var focus1 := get_viewport().gui_get_focus_owner()
	_record(
		"title_menu_nav_to_coop",
		focus1 != null and focus1.name == "CoopStartBtn",
		"focus=%s" % (focus1.name if focus1 != null else "null")
	)

	_tap_joy_button(PAD_P1, JOY_BUTTON_A)
	await _step_process(3)

	var game: Node = main_node.get("_active_scene")
	var cutscene: Node = game.get("_cutscene") if game != null else null
	var hud: Node = game.get("_hud") if game != null else null
	_record(
		"coop_launch_and_intro_cutscene",
		game != null and GameData.coop_mode and cutscene != null and bool(cutscene.call("is_active")) and get_tree().paused,
		"coop=%s cutscene_active=%s paused=%s" % [str(GameData.coop_mode), str(cutscene != null and bool(cutscene.call("is_active"))), str(get_tree().paused)]
	)
	if game == null or cutscene == null or hud == null:
		await _finish(main_node, receipt_path)
		return

	# Verify wrong-seat Pad 9 cannot skip cutscene
	_tap_joy_button(PAD_UNASSIGNED, JOY_BUTTON_B)
	await _step_process(2)
	_record(
		"cutscene_wrong_seat_blocked",
		cutscene != null and bool(cutscene.call("is_active")) and get_tree().paused,
		"Pad#%d B press ignored during cutscene" % PAD_UNASSIGNED
	)

	# Skip intro cutscene via normal assigned seat input (Pad 4 B button)
	_tap_joy_button(PAD_P1, JOY_BUTTON_B)
	await _step_process(3)

	var p1: CharacterBody2D = game.get("_player") as CharacterBody2D
	var p2: CharacterBody2D = game.get("_player2") as CharacterBody2D
	_record(
		"act1_coop_spawned_after_cutscene",
		not bool(cutscene.call("is_active")) and not get_tree().paused and p1 != null and p2 != null,
		"p1=%s p2=%s paused=%s" % [str(p1 != null), str(p2 != null), str(get_tree().paused)]
	)
	if p1 == null or p2 == null or hud == null:
		await _finish(main_node, receipt_path)
		return

	await _wait_players_settled(p1, p2, game)

	# 2. Independent opposite horizontal movement: Pad 4 left, Pad 7 right
	var p1_x0 := p1.global_position.x
	var p2_x0 := p2.global_position.x
	_send_joy_axis(PAD_P1, JOY_AXIS_LEFT_X, -1.0)
	_send_joy_axis(PAD_P2, JOY_AXIS_LEFT_X, 1.0)
	await _step_physics(12)
	_send_joy_axis(PAD_P1, JOY_AXIS_LEFT_X, 0.0)
	_send_joy_axis(PAD_P2, JOY_AXIS_LEFT_X, 0.0)
	var p1_dx_a := p1.global_position.x - p1_x0
	var p2_dx_a := p2.global_position.x - p2_x0
	_record(
		"opposite_move_p1_left_p2_right",
		p1_dx_a < -20.0 and p2_dx_a > 20.0,
		"p1_dx=%.1f p2_dx=%.1f" % [p1_dx_a, p2_dx_a]
	)
	await _wait_players_settled(p1, p2, game)

	# Reverse opposite horizontal movement: Pad 4 right, Pad 7 left
	var p1_x1 := p1.global_position.x
	var p2_x1 := p2.global_position.x
	_send_joy_axis(PAD_P1, JOY_AXIS_LEFT_X, 1.0)
	_send_joy_axis(PAD_P2, JOY_AXIS_LEFT_X, -1.0)
	await _step_physics(12)
	_send_joy_axis(PAD_P1, JOY_AXIS_LEFT_X, 0.0)
	_send_joy_axis(PAD_P2, JOY_AXIS_LEFT_X, 0.0)
	var p1_dx_b := p1.global_position.x - p1_x1
	var p2_dx_b := p2.global_position.x - p2_x1
	_record(
		"opposite_move_p1_right_p2_left",
		p1_dx_b > 20.0 and p2_dx_b < -20.0,
		"p1_dx=%.1f p2_dx=%.1f" % [p1_dx_b, p2_dx_b]
	)
	await _wait_players_settled(p1, p2, game)

	# Independent Jump & Dash for P1 (Pad 4) without affecting P2
	var p1_y0 := p1.global_position.y
	var p2_y0 := p2.global_position.y
	_tap_joy_button(PAD_P1, JOY_BUTTON_A)
	await _step_physics(5)
	var p1_dy := p1.global_position.y - p1_y0
	var p2_dy := p2.global_position.y - p2_y0
	_record(
		"independent_jump_p1_only",
		p1_dy < -20.0 and absf(p2_dy) < 2.0,
		"p1_dy=%.1f p2_dy=%.1f" % [p1_dy, p2_dy]
	)
	await _wait_players_settled(p1, p2, game)

	_tap_joy_button(PAD_P1, JOY_BUTTON_LEFT_SHOULDER)
	await _step_physics(3)
	_record(
		"independent_dash_p1_only",
		bool(p1.get("is_dashing")) and not bool(p2.get("is_dashing")),
		"p1_dashing=%s p2_dashing=%s" % [str(p1.get("is_dashing")), str(p2.get("is_dashing"))]
	)
	await _wait_players_settled(p1, p2, game)

	# Independent Jump & Dash for P2 (Pad 7) without affecting P1
	p1_y0 = p1.global_position.y
	p2_y0 = p2.global_position.y
	_tap_joy_button(PAD_P2, JOY_BUTTON_A)
	await _step_physics(5)
	p1_dy = p1.global_position.y - p1_y0
	p2_dy = p2.global_position.y - p2_y0
	_record(
		"independent_jump_p2_only",
		p2_dy < -20.0 and absf(p1_dy) < 2.0,
		"p1_dy=%.1f p2_dy=%.1f" % [p1_dy, p2_dy]
	)
	await _wait_players_settled(p1, p2, game)

	_tap_joy_button(PAD_P2, JOY_BUTTON_LEFT_SHOULDER)
	await _step_physics(3)
	_record(
		"independent_dash_p2_only",
		bool(p2.get("is_dashing")) and not bool(p1.get("is_dashing")),
		"p1_dashing=%s p2_dashing=%s" % [str(p1.get("is_dashing")), str(p2.get("is_dashing"))]
	)
	await _wait_players_settled(p1, p2, game)

	# 3. Shared keyboard preservation (P1 A/D, P2 J/L independently)
	var kb_p1_x0 := p1.global_position.x
	var kb_p2_x0 := p2.global_position.x
	_send_key(KEY_D, true, 100)
	await _step_physics(10)
	_send_key(KEY_D, false, 100)
	var kb_p1_dx := p1.global_position.x - kb_p1_x0
	var kb_p2_drift := absf(p2.global_position.x - kb_p2_x0)
	_record(
		"shared_keyboard_p1_only",
		kb_p1_dx > 15.0 and kb_p2_drift < 1.0,
		"p1_dx=%.1f p2_drift=%.2f" % [kb_p1_dx, kb_p2_drift]
	)
	await _wait_players_settled(p1, p2, game)

	kb_p1_x0 = p1.global_position.x
	kb_p2_x0 = p2.global_position.x
	_send_key(KEY_L, true, 108)
	await _step_physics(10)
	_send_key(KEY_L, false, 108)
	var kb_p2_dx := p2.global_position.x - kb_p2_x0
	var kb_p1_drift := absf(p1.global_position.x - kb_p1_x0)
	_record(
		"shared_keyboard_p2_only",
		kb_p2_dx > 15.0 and kb_p1_drift < 1.0,
		"p2_dx=%.1f p1_drift=%.2f" % [kb_p2_dx, kb_p1_drift]
	)
	await _wait_players_settled(p1, p2, game)

	# Simultaneous opposite shared keyboard: P1 A (left) + P2 L (right)
	kb_p1_x0 = p1.global_position.x
	kb_p2_x0 = p2.global_position.x
	_send_key(KEY_A, true, 97)
	_send_key(KEY_L, true, 108)
	await _step_physics(10)
	_send_key(KEY_A, false, 97)
	_send_key(KEY_L, false, 108)
	_record(
		"shared_keyboard_simultaneous_opposite",
		(p1.global_position.x - kb_p1_x0) < -15.0 and (p2.global_position.x - kb_p2_x0) > 15.0,
		"p1_dx=%.1f p2_dx=%.1f" % [p1.global_position.x - kb_p1_x0, p2.global_position.x - kb_p2_x0]
	)
	await _wait_players_settled(p1, p2, game)

	# 4. Team weapon switching via real input (unlock arsenal by typing "andrew" through InputEventKey!)
	await _type_word("andrew")
	await _step_process(2)
	await _wait_players_settled(p1, p2, game)
	_record(
		"arsenal_unlocked_via_input",
		GameData.andrew_mode and bool(GameData.weapons["shotgun"]["have"]) and bool(GameData.weapons["minigun"]["have"]) and bool(GameData.weapons["lasergun"]["have"]) and GameData.active_weapon == "pistol",
		"andrew=%s active=%s" % [str(GameData.andrew_mode), GameData.active_weapon]
	)

	_tap_joy_button(PAD_P1, JOY_BUTTON_RIGHT_SHOULDER)
	await _step_process(2)
	var w1 := GameData.active_weapon
	_tap_joy_button(PAD_P2, JOY_BUTTON_RIGHT_SHOULDER)
	await _step_process(2)
	var w2 := GameData.active_weapon
	_tap_joy_button(PAD_P2, JOY_BUTTON_X)
	await _step_process(2)
	var w3 := GameData.active_weapon
	_tap_joy_button(PAD_P1, JOY_BUTTON_X)
	await _step_process(2)
	var w4 := GameData.active_weapon
	_tap_joy_button(PAD_P2, JOY_BUTTON_Y)
	await _step_process(2)
	var w5 := GameData.active_weapon
	_tap_joy_button(PAD_P1, JOY_BUTTON_X)
	await _step_process(2)
	var w6 := GameData.active_weapon
	_record(
		"weapon_cycle_exactly_once_both_seats",
		w1 == "shotgun" and w2 == "minigun" and w3 == "shotgun" and w4 == "pistol" and w5 == "shotgun" and w6 == "pistol",
		"seq=%s -> %s -> %s -> %s -> %s -> %s" % [w1, w2, w3, w4, w5, w6]
	)

	# 5. Pause & Resume from BOTH seats + Cross-Seat + Visible Focus + Frozen World + Wrong-Seat Pause Nav Isolation
	# Give P1 real motion right before P2 pauses so freeze test proves velocity/physics actually halt!
	_send_joy_axis(PAD_P1, JOY_AXIS_LEFT_X, 1.0)
	await _step_physics(3)
	_tap_joy_button(PAD_P2, JOY_BUTTON_START)
	await _step_process(2)

	var resume_btn: Button = hud.call("get_pause_resume_button") as Button
	var pause_actor_p2 := str(hud.call("get_pause_actor_text"))
	var pause_seats_p2 := str(hud.call("get_pause_seats_text"))
	var pause_focus_p2 := get_viewport().gui_get_focus_owner()
	_record(
		"pause_from_p2_with_focus_and_labels",
		get_tree().paused
		and bool(hud.call("is_pause_open"))
		and pause_actor_p2.contains("P2")
		and pause_actor_p2.contains(str(PAD_P2))
		and pause_seats_p2.contains("P1: PAD #%d" % PAD_P1)
		and pause_seats_p2.contains("P2: PAD #%d" % PAD_P2)
		and pause_focus_p2 == resume_btn,
		"paused=%s actor='%s' seats='%s' focus=%s" % [str(get_tree().paused), pause_actor_p2, pause_seats_p2, pause_focus_p2.name if pause_focus_p2 != null else "null"]
	)

	# Prove world is truly frozen while paused (even with Pad 4 stick held!)
	var frozen_p1_pos := p1.global_position
	var frozen_p2_pos := p2.global_position
	var frozen_anim := float(game.get("_conveyor_anim"))
	var frozen_spawn := float(game.get("_spawn_timer"))
	await _step_physics(15)
	await _step_process(15)
	_send_joy_axis(PAD_P1, JOY_AXIS_LEFT_X, 0.0)
	_record(
		"pause_freezes_world_and_physics",
		p1.global_position == frozen_p1_pos
		and p2.global_position == frozen_p2_pos
		and float(game.get("_conveyor_anim")) == frozen_anim
		and float(game.get("_spawn_timer")) == frozen_spawn,
		"p1_delta=%.3f p2_delta=%.3f anim_delta=%.4f spawn_delta=%.4f" % [
			p1.global_position.distance_to(frozen_p1_pos),
			p2.global_position.distance_to(frozen_p2_pos),
			absf(float(game.get("_conveyor_anim")) - frozen_anim),
			absf(float(game.get("_spawn_timer")) - frozen_spawn),
		]
	)

	# Unassigned Pad 9 must NOT navigate or dismiss Pause menu via ui_*!
	_tap_joy_button(PAD_UNASSIGNED, JOY_BUTTON_DPAD_RIGHT)
	_tap_joy_button(PAD_UNASSIGNED, JOY_BUTTON_A)
	_tap_joy_button(PAD_UNASSIGNED, JOY_BUTTON_B)
	_tap_joy_button(PAD_UNASSIGNED, JOY_BUTTON_START)
	await _step_process(2)
	var focus_after_pad9 := get_viewport().gui_get_focus_owner()
	_record(
		"pause_menu_wrong_seat_ui_isolated",
		get_tree().paused and bool(hud.call("is_pause_open")) and focus_after_pad9 == resume_btn,
		"paused=%s focus=%s" % [str(get_tree().paused), focus_after_pad9.name if focus_after_pad9 != null else "null"]
	)

	# Assigned Pad 7 CAN navigate pause menu buttons cleanly
	_tap_joy_button(PAD_P2, JOY_BUTTON_DPAD_RIGHT)
	await _step_process(2)
	var focus_nav_right := get_viewport().gui_get_focus_owner()
	_tap_joy_button(PAD_P2, JOY_BUTTON_DPAD_LEFT)
	await _step_process(2)
	var focus_nav_back := get_viewport().gui_get_focus_owner()
	_record(
		"pause_menu_assigned_seat_ui_nav",
		focus_nav_right != null and focus_nav_right != resume_btn and focus_nav_back == resume_btn,
		"right=%s back=%s" % [focus_nav_right.name if focus_nav_right != null else "null", focus_nav_back.name if focus_nav_back != null else "null"]
	)

	# Resume from P2 (Pad 7)
	_tap_joy_button(PAD_P2, JOY_BUTTON_START)
	await _step_process(2)
	_record(
		"resume_from_p2",
		not get_tree().paused and not bool(hud.call("is_pause_open")),
		"paused=%s pause_ui=%s" % [str(get_tree().paused), str(hud.call("is_pause_open"))]
	)

	# Pause & Resume from P1 (Pad 4)
	_tap_joy_button(PAD_P1, JOY_BUTTON_START)
	await _step_process(2)
	var pause_actor_p1 := str(hud.call("get_pause_actor_text"))
	var pause_focus_p1 := get_viewport().gui_get_focus_owner()
	_record(
		"pause_from_p1_with_focus",
		get_tree().paused and bool(hud.call("is_pause_open")) and pause_actor_p1.contains("P1") and pause_actor_p1.contains(str(PAD_P1)) and pause_focus_p1 == resume_btn,
		"paused=%s actor='%s' focus=%s" % [str(get_tree().paused), pause_actor_p1, pause_focus_p1.name if pause_focus_p1 != null else "null"]
	)

	_tap_joy_button(PAD_P1, JOY_BUTTON_START)
	await _step_process(2)
	_record(
		"resume_from_p1",
		not get_tree().paused and not bool(hud.call("is_pause_open")),
		"paused=%s" % str(get_tree().paused)
	)

	# Cross-seat pause/unpause: P1 pauses -> P2 unpauses
	_tap_joy_button(PAD_P1, JOY_BUTTON_START)
	await _step_process(2)
	var cross_paused := get_tree().paused
	_tap_joy_button(PAD_P2, JOY_BUTTON_START)
	await _step_process(2)
	_record(
		"cross_seat_pause_p1_unpause_p2",
		cross_paused and not get_tree().paused and not bool(hud.call("is_pause_open")),
		"p1_paused=%s after_p2_start_paused=%s" % [str(cross_paused), str(get_tree().paused)]
	)

	# Keyboard pause & resume (KEY_P)
	_tap_key(KEY_P, 112)
	await _step_process(2)
	var kb_paused := get_tree().paused and bool(hud.call("is_pause_open")) and str(hud.call("get_pause_actor_text")).contains("KEYBOARD")
	_tap_key(KEY_P, 112)
	await _step_process(2)
	_record(
		"keyboard_pause_and_resume",
		kb_paused and not get_tree().paused and not bool(hud.call("is_pause_open")),
		"kb_paused=%s after_resume_paused=%s" % [str(kb_paused), str(get_tree().paused)]
	)

	# 6. Wrong-seat negative oracle (Pad 9 injected with all controls) + explicit negative self-check!
	await _wait_players_settled(p1, p2, game)
	_clear_stray_hazards(game)
	var before_pad9 := _capture_gameplay_snapshot(p1, p2, game)
	_send_joy_axis(PAD_UNASSIGNED, JOY_AXIS_LEFT_X, 1.0)
	_send_joy_axis(PAD_UNASSIGNED, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_send_joy_button(PAD_UNASSIGNED, JOY_BUTTON_DPAD_RIGHT, true)
	_send_joy_button(PAD_UNASSIGNED, JOY_BUTTON_A, true)
	_send_joy_button(PAD_UNASSIGNED, JOY_BUTTON_LEFT_SHOULDER, true)
	_send_joy_button(PAD_UNASSIGNED, JOY_BUTTON_RIGHT_SHOULDER, true)
	_send_joy_button(PAD_UNASSIGNED, JOY_BUTTON_X, true)
	_send_joy_button(PAD_UNASSIGNED, JOY_BUTTON_START, true)
	await _step_physics(8)
	_release_all_joy(PAD_UNASSIGNED)
	await _step_process(2)
	var after_pad9 := _capture_gameplay_snapshot(p1, p2, game)
	var pad9_eval := _evaluate_wrong_seat_snapshot(before_pad9, after_pad9)
	_record(
		"wrong_seat_pad9_zero_effect",
		bool(pad9_eval["ok"]),
		"violations=%s" % str(pad9_eval["violations"])
	)

	# Explicit negative self-check: prove the oracle fails when wrong-seat input leaks!
	var leaked_snap := after_pad9.duplicate(true)
	leaked_snap["p1_pos"] = (before_pad9["p1_pos"] as Vector2) + Vector2(18.0, 0.0)
	leaked_snap["weapon"] = "shotgun"
	leaked_snap["paused"] = true
	var self_check_eval := _evaluate_wrong_seat_snapshot(before_pad9, leaked_snap)
	_record(
		"wrong_seat_oracle_negative_self_check",
		not bool(self_check_eval["ok"]) and (self_check_eval["violations"] as Array).size() >= 3,
		"detected_violations=%s" % str(self_check_eval["violations"])
	)

	# 7. Disconnect & Reassign Flow: Pad 7 disconnects -> Pad 4 rejected -> Pad 11 claims P2 -> Old Pad 7 ignored, New Pad 11 works!
	Input.joy_connection_changed.emit(PAD_P2, false)
	await _step_process(2)
	_record(
		"disconnect_p2_opens_reassign_prompt",
		get_tree().paused
		and SeatInput.reassign_mode
		and SeatInput.disconnected_seat == 1
		and SeatInput.get_seat_device(1) == -1
		and SeatInput.get_seat_device(0) == PAD_P1
		and bool(hud.call("is_disconnect_open")),
		"paused=%s reassign=%s disc_seat=%d p1=%d p2=%d ui=%s" % [
			str(get_tree().paused), str(SeatInput.reassign_mode), SeatInput.disconnected_seat,
			SeatInput.get_seat_device(0), SeatInput.get_seat_device(1), str(hud.call("is_disconnect_open"))
		]
	)

	# Attempt with P1's active Pad 4 -> MUST NOT steal P1's pad, prompt MUST stay active with clear feedback!
	_tap_joy_button(PAD_P1, JOY_BUTTON_A)
	await _step_process(2)
	var fb_text := str(hud.call("get_disconnect_feedback_text"))
	_record(
		"reassign_blocks_stealing_p1_pad",
		get_tree().paused
		and SeatInput.reassign_mode
		and bool(hud.call("is_disconnect_open"))
		and SeatInput.get_seat_device(0) == PAD_P1
		and SeatInput.get_seat_device(1) == -1
		and fb_text.contains("PAD #%d" % PAD_P1)
		and fb_text.contains("P1"),
		"p1=%d p2=%d ui=%s feedback='%s'" % [SeatInput.get_seat_device(0), SeatInput.get_seat_device(1), str(hud.call("is_disconnect_open")), fb_text]
	)

	# Press button on unassigned Pad 11 -> claims P2, closes prompt, resumes gameplay!
	_tap_joy_button(PAD_REPLACEMENT, JOY_BUTTON_A)
	await _step_process(2)
	_record(
		"reassign_unassigned_pad11_claims_p2",
		not get_tree().paused
		and not SeatInput.reassign_mode
		and not bool(hud.call("is_disconnect_open"))
		and SeatInput.get_seat_device(0) == PAD_P1
		and SeatInput.get_seat_device(1) == PAD_REPLACEMENT,
		"paused=%s reassign=%s ui=%s p1=%d p2=%d" % [
			str(get_tree().paused), str(SeatInput.reassign_mode), str(hud.call("is_disconnect_open")),
			SeatInput.get_seat_device(0), SeatInput.get_seat_device(1)
		]
	)

	# Prove old Pad 7 is now strictly wrong-seat (ZERO effect)
	await _wait_players_settled(p1, p2, game)
	_clear_stray_hazards(game)
	var before_old7 := _capture_gameplay_snapshot(p1, p2, game)
	_send_joy_axis(PAD_P2, JOY_AXIS_LEFT_X, 1.0)
	_send_joy_button(PAD_P2, JOY_BUTTON_A, true)
	_send_joy_button(PAD_P2, JOY_BUTTON_RIGHT_SHOULDER, true)
	_send_joy_button(PAD_P2, JOY_BUTTON_START, true)
	await _step_physics(8)
	_release_all_joy(PAD_P2)
	await _step_process(2)
	var after_old7 := _capture_gameplay_snapshot(p1, p2, game)
	var old7_eval := _evaluate_wrong_seat_snapshot(before_old7, after_old7)
	_record(
		"old_pad7_now_wrong_seat_zero_effect",
		bool(old7_eval["ok"]),
		"violations=%s" % str(old7_eval["violations"])
	)

	# Prove new Pad 11 controls P2 movement independently AND pauses/resumes cleanly!
	var p1_x_rep := p1.global_position.x
	var p2_x_rep := p2.global_position.x
	_send_joy_axis(PAD_REPLACEMENT, JOY_AXIS_LEFT_X, 1.0)
	await _step_physics(10)
	_send_joy_axis(PAD_REPLACEMENT, JOY_AXIS_LEFT_X, 0.0)
	var p2_dx_rep := p2.global_position.x - p2_x_rep
	var p1_drift_rep := absf(p1.global_position.x - p1_x_rep)
	_record(
		"reassigned_pad11_moves_p2_only",
		p2_dx_rep > 15.0 and p1_drift_rep < 1.0,
		"p2_dx=%.1f p1_drift=%.2f" % [p2_dx_rep, p1_drift_rep]
	)

	_tap_joy_button(PAD_REPLACEMENT, JOY_BUTTON_START)
	await _step_process(2)
	var rep_actor := str(hud.call("get_pause_actor_text"))
	var rep_seats := str(hud.call("get_pause_seats_text"))
	var rep_paused_ok := get_tree().paused and bool(hud.call("is_pause_open")) and rep_actor.contains("P2") and rep_actor.contains(str(PAD_REPLACEMENT)) and rep_seats.contains("P2: PAD #%d" % PAD_REPLACEMENT)
	_tap_joy_button(PAD_REPLACEMENT, JOY_BUTTON_START)
	await _step_process(2)
	_record(
		"reassigned_pad11_pause_and_resume",
		rep_paused_ok and not get_tree().paused and not bool(hud.call("is_pause_open")),
		"actor='%s' seats='%s' resumed=%s" % [rep_actor, rep_seats, str(not get_tree().paused)]
	)

	await _check_single_pad_arcade(main_node)
	await _finish(main_node, receipt_path)


func _check_single_pad_arcade(main_node: Node) -> void:
	main_node.call("_show_menu")
	await _step_process(3)
	SeatInput.unassign_seat(1)
	var campaign := GameData.snapshot_persisted_campaign_state()
	for i in 6:
		if _focused("ModeSelectBtn"):
			break
		_tap_joy_button(PAD_P1, JOY_BUTTON_DPAD_DOWN)
		await _step_process(2)
	_tap_joy_button(PAD_P1, JOY_BUTTON_A)
	await _step_process(3)
	_tap_joy_button(PAD_P1, JOY_BUTTON_B)
	await _step_process(2)
	_record("arcade_back_restores_focus", _focused("ModeSelectBtn"), "B returns to Arcade")
	_tap_joy_button(PAD_P1, JOY_BUTTON_A)
	await _step_process(3)
	# Move down to Horde, then across to the co-op column.
	for button in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT]:
		_tap_joy_button(PAD_P1, button)
		await _step_process(2)
	_tap_joy_button(PAD_P1, JOY_BUTTON_A)
	await _step_process(3)
	_record("one_pad_prompts_seat", _focused("PadSeat0"), "one controller connected")
	if not _focused("PadSeat0"):
		return
	_tap_joy_button(PAD_P1, JOY_BUTTON_DPAD_DOWN)
	await _step_process(2)
	_tap_joy_button(PAD_P1, JOY_BUTTON_A)
	await _step_process(5)
	var game: Node = main_node.get("_active_scene")
	_record(
		"keyboard_p1_controller_p2_horde",
		game != null and game.get("_player2") != null and GameData.coop_mode and GameData.endless_mode
		and SeatInput.get_seat_device(0) == -1 and SeatInput.get_seat_device(1) == PAD_P1
		and campaign == GameData.snapshot_persisted_campaign_state(),
		SeatInput.get_ownership_summary()
	)
	main_node.call("_show_menu")
	await _step_process(3)
	_record("solo_reclaims_only_pad", SeatInput.get_device_seat(PAD_P1) == 0, "P1 restored")


func _focused(button_name: String) -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus != null and focus.name == button_name


func _finish(main_node: Node, receipt_path: String) -> void:
	_finished = true
	main_node.call("_show_menu")
	await _step_process(2)

	var total := _results.size()
	var passed_count := total - _failed
	var all_passed := _failed == 0

	if receipt_path != "":
		var receipt := {
			"issue": 5,
			"suite": "coop_ownership_verifier",
			"proof_scope": "synthetic_input_events",
			"physical_controller_proof": "tracked_separately_requires_physical_hardware",
			"devices": {
				"p1_initial": PAD_P1,
				"p2_initial": PAD_P2,
				"wrong_seat": PAD_UNASSIGNED,
				"p2_reassigned": PAD_REPLACEMENT,
			},
			"passed": all_passed,
			"checks_passed": passed_count,
			"checks_total": total,
			"timestamp_utc": Time.get_datetime_string_from_system(true),
			"checks": _results,
		}
		var dir_path := receipt_path.get_base_dir()
		if dir_path != "":
			DirAccess.make_dir_recursive_absolute(dir_path)
		var f := FileAccess.open(receipt_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(receipt, "\t") + "\n")
			f.close()
			print("[COOP-VERIFY] Wrote JSON receipt to: %s" % receipt_path)
		else:
			print("[COOP-VERIFY] WARN: Could not write receipt to: %s" % receipt_path)

	if all_passed:
		print("[COOP-VERIFY] ALL CHECKS PASSED (%d/%d)!" % [passed_count, total])
		get_tree().quit(0)
	else:
		print("[COOP-VERIFY] FAILED (%d/%d passed, %d failed)!" % [passed_count, total, _failed])
		get_tree().quit(1)


func _record(check_name: String, ok: bool, detail: String) -> void:
	_results.append({
		"name": check_name,
		"passed": ok,
		"detail": detail,
	})
	if ok:
		print("[COOP-VERIFY] PASS %s: %s" % [check_name, detail])
	else:
		_failed += 1
		print("[COOP-VERIFY] FAIL %s: %s" % [check_name, detail])


func _capture_gameplay_snapshot(p1: CharacterBody2D, p2: CharacterBody2D, game: Node) -> Dictionary:
	return {
		"p1_pos": p1.global_position,
		"p2_pos": p2.global_position,
		"p1_vel": p1.velocity,
		"p2_vel": p2.velocity,
		"p1_dash": bool(p1.get("is_dashing")),
		"p2_dash": bool(p2.get("is_dashing")),
		"weapon": GameData.active_weapon,
		"paused": get_tree().paused,
		"bullets": _count_player_bullets(game),
	}


func _evaluate_wrong_seat_snapshot(before: Dictionary, after: Dictionary) -> Dictionary:
	var violations: Array[String] = []
	var p1_move := (before["p1_pos"] as Vector2).distance_to(after["p1_pos"] as Vector2)
	var p2_move := (before["p2_pos"] as Vector2).distance_to(after["p2_pos"] as Vector2)
	if p1_move > 0.05:
		violations.append("p1_moved=%.2f" % p1_move)
	if p2_move > 0.05:
		violations.append("p2_moved=%.2f" % p2_move)
	if (after["p1_vel"] as Vector2).length() > 0.5:
		violations.append("p1_vel=%.2f" % (after["p1_vel"] as Vector2).length())
	if (after["p2_vel"] as Vector2).length() > 0.5:
		violations.append("p2_vel=%.2f" % (after["p2_vel"] as Vector2).length())
	if bool(after["p1_dash"]) or bool(after["p2_dash"]):
		violations.append("dash_triggered")
	if str(before["weapon"]) != str(after["weapon"]):
		violations.append("weapon_changed:%s->%s" % [str(before["weapon"]), str(after["weapon"])])
	if bool(before["paused"]) != bool(after["paused"]):
		violations.append("pause_toggled")
	if int(after["bullets"]) > int(before["bullets"]):
		violations.append("bullets_spawned=%d" % (int(after["bullets"]) - int(before["bullets"])))
	return {
		"ok": violations.is_empty(),
		"violations": violations,
	}


func _count_player_bullets(game: Node) -> int:
	var count := 0
	for c in game.get_children():
		if c is Area2D and (c as Area2D).collision_layer == 8:
			count += 1
	return count


func _clear_stray_hazards(game: Node) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	var enc = game.get("_act1_encounter")
	if enc != null and is_instance_valid(enc):
		(enc as Node).queue_free()
		game.set("_act1_encounter", null)
	for c in game.get_children():
		if c is Area2D and (c as Area2D).collision_layer == 16:
			c.queue_free()


func _wait_players_settled(p1: CharacterBody2D, p2: CharacterBody2D, game: Node) -> void:
	_clear_stray_hazards(game)
	for _i in range(60):
		await get_tree().physics_frame
		if Engine.time_scale >= 0.99 and p1.is_on_floor() and p2.is_on_floor() and p1.velocity.length() < 1.0 and p2.velocity.length() < 1.0 and not bool(p1.get("is_dashing")) and not bool(p2.get("is_dashing")):
			_clear_stray_hazards(game)
			return
	_clear_stray_hazards(game)


func _step_physics(count: int) -> void:
	for _i in range(count):
		await get_tree().physics_frame


func _step_process(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _send_joy_button(device_id: int, button_index: int, pressed: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = device_id
	ev.button_index = button_index as JoyButton
	ev.pressed = pressed
	ev.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tap_joy_button(device_id: int, button_index: int) -> void:
	_send_joy_button(device_id, button_index, true)
	_send_joy_button(device_id, button_index, false)


func _send_joy_axis(device_id: int, axis: int, val: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = device_id
	ev.axis = axis as JoyAxis
	ev.axis_value = val
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _release_all_joy(device_id: int) -> void:
	_send_joy_axis(device_id, JOY_AXIS_LEFT_X, 0.0)
	_send_joy_axis(device_id, JOY_AXIS_LEFT_Y, 0.0)
	_send_joy_axis(device_id, JOY_AXIS_RIGHT_X, 0.0)
	_send_joy_axis(device_id, JOY_AXIS_RIGHT_Y, 0.0)
	_send_joy_axis(device_id, JOY_AXIS_TRIGGER_LEFT, 0.0)
	_send_joy_axis(device_id, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	for btn in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
		_send_joy_button(device_id, btn, false)


func _send_key(keycode: Key, pressed: bool, unicode_val: int = 0) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.unicode = unicode_val
	ev.pressed = pressed
	ev.echo = false
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tap_key(keycode: Key, unicode_val: int = 0) -> void:
	_send_key(keycode, true, unicode_val)
	_send_key(keycode, false, unicode_val)


func _type_word(word: String) -> void:
	var key_map := {
		"a": KEY_A, "n": KEY_N, "d": KEY_D, "r": KEY_R, "e": KEY_E, "w": KEY_W,
	}
	for i in range(word.length()):
		var ch := word.substr(i, 1)
		var kc: Key = key_map.get(ch, KEY_NONE)
		_tap_key(kc, ch.unicode_at(0))
		await get_tree().process_frame


func _parse_receipt_path() -> String:
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		var a := args[i]
		if a.begins_with("--receipt-out="):
			return a.substr("--receipt-out=".length())
		if a == "--receipt-out" and i + 1 < args.size():
			return args[i + 1]
	return ""
