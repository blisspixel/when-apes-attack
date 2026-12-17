extends Node

## Issue #6 Playable Chapter Receipt, Negative Twin & Museum Isolation Oracle (--verify-chapter).
## Runs at true playable 1.0x speed using ONLY ordinary UI & gameplay InputEvents
## (Input.parse_input_event + Input.flush_buffered_events + real physics/process frames).
## NEVER directly awards kills, clears _stage_cleared, calls _complete_stage(), or teleports Frodo.

const WATCHDOG_TIMEOUT_SEC := 90.0
const HOVER_APEX_TOLERANCE_PX := 18.0
const WHEELIE_DX_TOLERANCE_PX := 18.0
const CANONICAL_HOVER_HOLD_FRAMES := 27 # 0.45s at 60Hz

var _results: Array[Dictionary] = []
var _failed: int = 0
var _start_msec: int = 0
var _finished: bool = false
var _phys_frame: int = 0

var _held_keys: Dictionary = {}
var _replay_transitions: Array[Dictionary] = []
var _milestones: Array[Dictionary] = []
var _visual_captures: Array[String] = []

var _receipt_dir: String = ""
var _capture_visuals: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_start_msec = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	if _finished:
		return
	var elapsed_sec := float(Time.get_ticks_msec() - _start_msec) / 1000.0
	if elapsed_sec >= WATCHDOG_TIMEOUT_SEC:
		_finished = true
		_release_all_keys()
		print("[CHAPTER-VERIFY] FAIL watchdog_timeout: exceeded %.1fs wall-clock" % WATCHDOG_TIMEOUT_SEC)
		get_tree().quit(2)


func run(main_node: Node) -> void:
	print("[CHAPTER-VERIFY] Starting Issue #6 playable chapter receipt verifier (1.0x playable speed)...")
	_parse_args()
	if _receipt_dir != "":
		DirAccess.make_dir_recursive_absolute(_receipt_dir)

	# Ensure deterministic seed if none was explicitly provided on CLI
	if not GameData.deterministic_seed_enabled:
		GameData.configure_deterministic_seed(20000728)

	# Guard: confirm no gamepad overrides keyboard flow
	SeatInput.unassign_seat(0)
	SeatInput.unassign_seat(1)

	var negative_twin_data := {}
	var encounter_data := {}
	var progression_data := {}
	var museum_data := {}

	# =========================================================================
	# PASS 1 — NEGATIVE TWIN: Incomplete Objective Cannot Skip Locked Exit Gate
	# =========================================================================
	_add_milestone("pass1_start_title_menu")
	await _step_process(5)
	await _maybe_capture_visual("01-title-remake-vs-archive.png")

	if get_viewport().gui_get_focus_owner() == main_node.get("_continue_btn"):
		await _tap_key(KEY_DOWN)
		await _step_process(2)
	var focus_p1 := get_viewport().gui_get_focus_owner()
	_record(
		"pass1_title_initial_focus",
		focus_p1 != null and focus_p1.name == "CampaignStartBtn",
		"focus=%s" % (focus_p1.name if focus_p1 != null else "null")
	)

	await _tap_key(KEY_ENTER)
	await _step_process(4)

	var g1: Node = main_node.get("_active_scene")
	var c1: Node = g1.get("_cutscene") if g1 != null else null
	var h1: Node = g1.get("_hud") if g1 != null else null
	_record(
		"pass1_act1_cutscene_launched",
		g1 != null and c1 != null and bool(c1.call("is_active")) and get_tree().paused,
		"cutscene_active=%s paused=%s" % [str(c1 != null and bool(c1.call("is_active"))), str(get_tree().paused)]
	)
	if g1 == null or c1 == null or h1 == null:
		await _finish(main_node, negative_twin_data, encounter_data, progression_data, museum_data)
		return

	# Advance past Act 1 comic cutscene via normal Space presses
	await _advance_cutscene_with_space(c1)

	var p1_pass1 := g1.get("_player") as CharacterBody2D
	var p1_badge := str(h1.call("get_remake_badge_text"))
	var p1_obj := str(h1.call("get_objective_text"))
	var p1_intro_vis := bool(h1.call("is_stage_intro_visible"))
	_record(
		"pass1_act1_hud_and_deferred_intro",
		not bool(c1.call("is_active"))
		and not get_tree().paused
		and p1_badge.contains("2026+ MODERN REMAKE")
		and p1_obj == "ACT 1 · APES 0/16"
		and p1_intro_vis
		and not bool(g1.call("is_stage_cleared")),
		"badge='%s' obj='%s' intro_vis=%s cleared=%s" % [p1_badge, p1_obj, str(p1_intro_vis), str(g1.call("is_stage_cleared"))]
	)

	# Drive Frodo all the way right to locked Exit Gate (x >= 2030) via real movement/jump/hover/dash inputs ONLY, WITHOUT shooting!
	var reached_x := await _drive_right_to_locked_gate(g1, p1_pass1, 2030.0)
	await _maybe_capture_visual("03-act1-locked-gate.png")

	var blocks := int(g1.call("get_locked_gate_blocks"))
	var cleared_p1 := bool(g1.call("is_stage_cleared"))
	var shop_p1 := bool(h1.call("is_shop_open"))
	var stage_idx_p1 := GameData.stage_index
	negative_twin_data = {
		"reached_x": snappedf(reached_x, 0.1),
		"exit_x": float(g1.call("get_exit_x")),
		"stage_kills": GameData.stage_kills,
		"stage_cleared": cleared_p1,
		"locked_gate_blocks": blocks,
		"shop_opened": shop_p1,
		"stage_index": stage_idx_p1,
	}
	_record(
		"pass1_negative_twin_locked_gate_blocks_skip",
		reached_x >= 2030.0
		and not cleared_p1
		and blocks > 0
		and not shop_p1
		and stage_idx_p1 == 0
		and GameData.stage_kills < 16,
		"x=%.1f blocks=%d cleared=%s shop=%s stage_idx=%d kills=%d" % [reached_x, blocks, str(cleared_p1), str(shop_p1), stage_idx_p1, GameData.stage_kills]
	)
	_add_milestone("pass1_negative_twin_proven", negative_twin_data)

	# Exit cleanly back to Title Menu via Pause (Esc) -> Main Menu button (normal UI input!)
	var returned_p1 := await _pause_and_return_to_menu(main_node, h1)
	_record(
		"pass1_pause_return_to_title",
		returned_p1 and main_node.get("_active_scene") == null and bool((main_node.get("_menu_layer") as CanvasLayer).visible),
		"returned=%s" % str(returned_p1)
	)

	# =========================================================================
	# PASS 2 — FULL PLAYABLE CHAPTER SLICE (Title -> Act 1 -> Shop -> Act 2)
	# =========================================================================
	_add_milestone("pass2_start_campaign")
	await _step_process(4)
	var focus_p2 := get_viewport().gui_get_focus_owner()
	_record(
		"pass2_title_focus_ready",
		focus_p2 != null and focus_p2.name == "CampaignStartBtn",
		"focus=%s" % (focus_p2.name if focus_p2 != null else "null")
	)

	await _tap_key(KEY_ENTER)
	await _step_process(4)

	var g2: Node = main_node.get("_active_scene")
	var c2: Node = g2.get("_cutscene") if g2 != null else null
	var h2: Node = g2.get("_hud") if g2 != null else null
	if g2 == null or c2 == null or h2 == null:
		_record("pass2_act1_launched", false, "missing deluxe scene")
		await _finish(main_node, negative_twin_data, encounter_data, progression_data, museum_data)
		return

	await _advance_cutscene_with_space(c2)
	var p2_hero := g2.get("_player") as CharacterBody2D
	await _step_physics(6)

	var opening_obj := str(h2.call("get_objective_text"))
	var telemetry0: Dictionary = g2.call("get_encounter_telemetry")
	var hover_cue0 := bool((telemetry0.get("hover", {}) as Dictionary).get("anticipation_cue_visible", false))
	var wheelie_cue0 := bool((telemetry0.get("wheelie", {}) as Dictionary).get("anticipation_cue_visible", false))
	_record(
		"pass2_act1_opening_objective_and_cues",
		opening_obj == "ACT 1 · APES 0/16" and hover_cue0 and wheelie_cue0,
		"obj='%s' hover_cue=%s wheelie_cue=%s" % [opening_obj, str(hover_cue0), str(wheelie_cue0)]
	)

	# Move close to Act 1 opening clearing & execute Hover Beat (Attempt 1 -> Recovery -> Repeat -> Controlled)
	await _move_player_to_x(g2, p2_hero, 312.0, 14.0, true)
	await _maybe_capture_visual("02-act1-hover-wheelie-cue.png")

	await _perform_hover_encounter_beats(g2, p2_hero)
	await _perform_wheelie_encounter_beats(g2, p2_hero)

	encounter_data = g2.call("get_encounter_telemetry")
	var h_rep: Dictionary = encounter_data.get("hover", {})
	var w_rep: Dictionary = encounter_data.get("wheelie", {})

	var h_actual_apex_v = h_rep.get("actual_hover_apex_y", null)
	var h_preview_apex := float(h_rep.get("preview_hover_apex_y", 0.0))
	var h_err := absf(float(h_actual_apex_v) - h_preview_apex) if h_actual_apex_v != null else 999.0
	var h_ok := (
		bool(h_rep.get("anticipation_cue_visible", false))
		and bool(h_rep.get("first_intentional_use", false))
		and bool(h_rep.get("recovery", false))
		and bool(h_rep.get("intentional_repeat", false))
		and bool(h_rep.get("post_repeat_controlled_state", false))
		and h_actual_apex_v != null
		and h_err <= HOVER_APEX_TOLERANCE_PX
	)
	_record(
		"pass2_hover_encounter_preview_recovery_repeat",
		h_ok,
		"cue=%s use1=%s rec=%s rep=%s ctrl=%s preview_apex=%.1f actual_apex=%s err=%.1fpx (tol=%.1f)" % [
			str(h_rep.get("anticipation_cue_visible", false)),
			str(h_rep.get("first_intentional_use", false)),
			str(h_rep.get("recovery", false)),
			str(h_rep.get("intentional_repeat", false)),
			str(h_rep.get("post_repeat_controlled_state", false)),
			h_preview_apex,
			str(h_actual_apex_v),
			h_err,
			HOVER_APEX_TOLERANCE_PX,
		]
	)

	var w_actual_dx_v = w_rep.get("actual_dash_dx", null)
	var w_preview_dx := float(w_rep.get("preview_dash_dx", 0.0))
	var w_err := absf(float(w_actual_dx_v) - w_preview_dx) if w_actual_dx_v != null else 999.0
	var w_ok := (
		bool(w_rep.get("anticipation_cue_visible", false))
		and bool(w_rep.get("first_intentional_use", false))
		and bool(w_rep.get("recovery", false))
		and bool(w_rep.get("intentional_repeat", false))
		and bool(w_rep.get("post_repeat_controlled_state", false))
		and w_actual_dx_v != null
		and w_err <= WHEELIE_DX_TOLERANCE_PX
	)
	_record(
		"pass2_wheelie_encounter_preview_recovery_repeat",
		w_ok,
		"cue=%s use1=%s rec=%s rep=%s ctrl=%s preview_dx=%.1f actual_dx=%s err=%.1fpx (tol=%.1f)" % [
			str(w_rep.get("anticipation_cue_visible", false)),
			str(w_rep.get("first_intentional_use", false)),
			str(w_rep.get("recovery", false)),
			str(w_rep.get("intentional_repeat", false)),
			str(w_rep.get("post_repeat_controlled_state", false)),
			w_preview_dx,
			str(w_actual_dx_v),
			w_err,
			WHEELIE_DX_TOLERANCE_PX,
		]
	)
	_add_milestone("pass2_encounter_complete", {
		"hover_err_px": snappedf(h_err, 0.1),
		"wheelie_err_px": snappedf(w_err, 0.1),
	})

	# Play through Act 1 objective (16 apes + PALM-CANNON SILVERBACK mid-boss) using ONLY ordinary combat inputs!
	var combat_summary := await _play_act1_objective_to_clear(g2, p2_hero)
	var obj_after_clear := str(h2.call("get_objective_text"))
	_record(
		"pass2_act1_objective_and_midboss_cleared",
		bool(g2.call("is_stage_cleared"))
		and bool(combat_summary["mid_boss_seen"])
		and GameData.stage_kills >= 16
		and obj_after_clear == "ACT 1 · ROLL TO EXIT >>>",
		"cleared=%s mid_boss=%s kills=%d score=%d obj='%s'" % [
			str(g2.call("is_stage_cleared")),
			str(combat_summary["mid_boss_seen"]),
			GameData.stage_kills,
			GameData.score,
			obj_after_clear,
		]
	)
	_add_milestone("pass2_act1_cleared", combat_summary)

	# Roll right into unlocked Exit Gate via ordinary inputs -> Scrap Shop opens!
	var shop_opened := await _roll_to_unlocked_exit(g2, h2, p2_hero)
	var shop_focus := get_viewport().gui_get_focus_owner()
	_record(
		"pass2_unlocked_exit_opens_shop_with_focus",
		shop_opened and get_tree().paused and shop_focus != null and shop_focus.name == "ShopNextBtn",
		"shop_open=%s paused=%s focus=%s bananas=%d" % [str(shop_opened), str(get_tree().paused), shop_focus.name if shop_focus != null else "null", GameData.bananas]
	)
	await _maybe_capture_visual("04-act1-shop-to-act2.png")

	# Optionally purchase an affordable upgrade via normal UI input, then activate LAUNCH NEXT ACT >>>!
	var bought_upgrade := ""
	if shop_opened:
		var upgs_before := GameData.owned_upgrades.keys()
		await _tap_key(KEY_UP)
		await _step_process(2)
		var f_up := get_viewport().gui_get_focus_owner()
		if f_up is Button and f_up.name.begins_with("ShopBuyBtn_") and not (f_up as Button).disabled:
			await _tap_key(KEY_ENTER)
			await _step_process(3)
			for k in GameData.owned_upgrades.keys():
				if not (k in upgs_before):
					bought_upgrade = str(k)
		# Ensure ShopNextBtn is focused via normal UI nav before activating
		var cur_f := get_viewport().gui_get_focus_owner()
		if cur_f == null or cur_f.name != "ShopNextBtn":
			for _i in range(4):
				await _tap_key(KEY_DOWN)
				await _step_process(2)
				cur_f = get_viewport().gui_get_focus_owner()
				if cur_f != null and cur_f.name == "ShopNextBtn":
					break
			if cur_f == null or cur_f.name != "ShopNextBtn":
				await _tap_key(KEY_RIGHT)
				await _step_process(2)
		await _tap_key(KEY_ENTER)
		await _step_process(6)

	var act2_stage := GameData.get_current_stage()
	var shotgun_crate_found := _has_weapon_crate(g2, "shotgun")
	var cp := GameData.campaign_checkpoint
	progression_data = {
		"act2_stage_index": GameData.stage_index,
		"act2_stage_code": str(act2_stage["code"]),
		"act2_stage_name": str(act2_stage["name"]),
		"score": GameData.score,
		"bananas": GameData.bananas,
		"total_kills": GameData.total_kills,
		"lives": GameData.lives,
		"shop_upgrade_purchased": bought_upgrade,
		"shotgun_crate_present": shotgun_crate_found,
		"checkpoint_stage_index": int(cp.get("stage_index", -1)),
		"checkpoint_stage_code": str(cp.get("stage_code", "")),
	}
	_record(
		"pass2_shop_advances_to_act2_with_preserved_progress",
		not bool(h2.call("is_shop_open"))
		and not get_tree().paused
		and GameData.stage_index == 1
		and str(act2_stage["name"]) == "THE DEEP ALIEN FOREST"
		and GameData.score > 0
		and GameData.total_kills >= 16
		and int(cp.get("stage_index", -1)) == 1
		and str(cp.get("stage_code", "")) == "ACT 2"
		and shotgun_crate_found,
		"stage=%d (%s) score=%d kills=%d cp_stage=%s bought='%s' shotgun_crate=%s" % [
			GameData.stage_index, str(act2_stage["name"]), GameData.score, GameData.total_kills,
			str(cp.get("stage_code", "")), bought_upgrade, str(shotgun_crate_found)
		]
	)
	_add_milestone("pass2_act2_loaded", progression_data)

	# =========================================================================
	# PASS 3 — SEPARATED 2000 MUSEUM ENTRY/RETURN & PROGRESS PRESERVATION
	# =========================================================================
	var pre_museum_snapshot := GameData.snapshot_modern_campaign_progress()
	var pre_museum_snap_json := JSON.stringify(pre_museum_snapshot)
	var pre_museum_save_text := _read_text_file(GameData.save_path)

	var returned_p2 := await _pause_and_return_to_menu(main_node, h2)
	_record(
		"pass3_return_to_title_from_act2",
		returned_p2 and main_node.get("_active_scene") == null and bool((main_node.get("_menu_layer") as CanvasLayer).visible),
		"returned=%s" % str(returned_p2)
	)

	# Verify Title Menu clearly separates 2026+ Modern Remake vs July 2000 Historical Original Archive
	var menu_root := main_node.get("_menu_root") as Control
	var campaign := menu_root.find_child("CampaignStartBtn", true, false) as Button
	var museum_btn := menu_root.find_child("MuseumStartBtn", true, false) as Button
	var reached_museum_btn := false
	for _i in range(6):
		var cur_f := get_viewport().gui_get_focus_owner()
		if cur_f != null and cur_f.name == "MuseumStartBtn":
			reached_museum_btn = true
			break
		await _tap_key(KEY_DOWN)
		await _step_process(2)
	if not reached_museum_btn:
		var cur_f2 := get_viewport().gui_get_focus_owner()
		reached_museum_btn = cur_f2 != null and cur_f2.name == "MuseumStartBtn"

	var caption := main_node.get("_caption") as Label
	_record(
		"pass3_title_menu_remake_vs_archive_labeling",
		campaign.is_visible_in_tree() and "CAMPAIGN" in campaign.text
		and museum_btn.is_visible_in_tree() and museum_btn.text == "PLAY ORIGINAL"
		and museum_btn.get_node("Detail").text == "July 2000"
		and "DigiPen Summer Camp" in caption.text and "Separate from Campaign" in caption.text,
		caption.text
	)
	var cover := menu_root.find_child("TitlePoster", true, false) as TextureRect
	_record(
		"pass3_original_poster_visible",
		reached_museum_btn and cover != null and cover.texture == preload("res://assets/bg/title.png"),
		"Choosing Original previews the camp title"
	)

	await _tap_key(KEY_ENTER)
	await _step_process(4)

	var museum: Node = main_node.get("_active_scene")
	var plaque_txt := str(museum.call("get_archive_plaque_text")) if (museum != null and museum.has_method("get_archive_plaque_text")) else ""
	_record(
		"pass3_enter_museum_via_ui_and_verify_plaque",
		reached_museum_btn
		and museum != null
		and plaque_txt.contains("HISTORICAL ORIGINAL ARCHIVE")
		and plaque_txt.contains("JULY 28, 2000")
		and plaque_txt.contains("ISOLATED FROM 2026+ CAMPAIGN"),
		"nav_ok=%s plaque='%s'" % [str(reached_museum_btn), plaque_txt]
	)

	# Step through 2000 title -> 2000 menu -> live 2000 gameplay via normal keyboard inputs
	var m_mode_after_start := -1
	var m_steps := 0
	if museum != null and museum.has_method("get_museum_mode"):
		# Title (0) -> Menu (1) via Space
		await _tap_key(KEY_SPACE, 32)
		await _step_process(3)
		# Menu START (default cursor 1) -> Gameplay (2) via Enter
		await _tap_key(KEY_ENTER)
		await _step_process(3)
		m_mode_after_start = int(museum.call("get_museum_mode"))
		# Stay past the first ape spawn on tick 25. The modern secret must be inert.
		_set_key(KEY_D, true, 100)
		_set_key(KEY_RIGHT, true)
		await _step_physics(90)
		_set_key(KEY_D, false, 100)
		_set_key(KEY_RIGHT, false)
		for letter in [KEY_A, KEY_N, KEY_D, KEY_R, KEY_E, KEY_W]:
			await _tap_key(letter, letter + 32)
		_record(
			"pass3_museum_ignores_modern_secret",
			not GameData.andrew_mode and GameData.bananas == pre_museum_snapshot["bananas"],
			"andrew=%s bananas=%d" % [str(GameData.andrew_mode), GameData.bananas]
		)
		m_steps = int(museum.call("get_steps_executed"))
		await _maybe_capture_visual("05-museum-isolated.png")

		# Exit Museum cleanly via normal Esc input
		await _tap_key(KEY_ESCAPE)
		await _step_process(4)

	var back_on_title_after_museum := main_node.get("_active_scene") == null and bool((main_node.get("_menu_layer") as CanvasLayer).visible)
	var post_museum_snapshot := GameData.snapshot_modern_campaign_progress()
	var post_museum_snap_json := JSON.stringify(post_museum_snapshot)
	var post_museum_save_text := _read_text_file(GameData.save_path)
	var snapshot_identical := (pre_museum_snap_json == post_museum_snap_json)
	var save_file_identical := (pre_museum_save_text != "" and pre_museum_save_text == post_museum_save_text)

	museum_data = {
		"archive_plaque": plaque_txt,
		"entered_live_2000_mode": m_mode_after_start == 2,
		"og_2000_steps_executed": m_steps,
		"returned_to_title_via_esc": back_on_title_after_museum,
		"modern_snapshot_identical": snapshot_identical,
		"checkpoint_file_identical": save_file_identical,
		"preserved_stage_index": int(post_museum_snapshot.get("stage_index", -1)),
		"preserved_score": int(post_museum_snapshot.get("score", 0)),
		"preserved_kills": int(post_museum_snapshot.get("total_kills", 0)),
	}
	_record(
		"pass3_museum_gameplay_exit_and_progress_isolation",
		m_mode_after_start == 2
		and m_steps >= 25
		and back_on_title_after_museum
		and snapshot_identical
		and save_file_identical,
		"mode=%d steps=%d title_back=%s snap_same=%s file_same=%s" % [
			m_mode_after_start, m_steps, str(back_on_title_after_museum), str(snapshot_identical), str(save_file_identical)
		]
	)
	_add_milestone("pass3_museum_isolation_verified", museum_data)

	# Practice Act 1 through normal inputs, then let the separate reopen
	# process prove that Continue still starts the same Act 2 run.
	await _tap_key(KEY_DOWN)
	await _step_process(2)
	await _tap_key(KEY_ENTER)
	await _step_process(3)
	await _tap_key(KEY_ENTER)
	await _step_process(4)
	var practice: Node = main_node.get("_active_scene")
	var practice_ok := GameData.practice_mode and GameData.stage_index == 0 and practice != null
	if practice_ok:
		_set_key(KEY_D, true)
		await _step_physics(25)
		_set_key(KEY_D, false)
		practice_ok = await _pause_and_return_to_menu(main_node, practice.get("_hud"))
	_record(
		"pass4_practice_keeps_campaign",
		practice_ok and not GameData.practice_mode
		and get_viewport().gui_get_focus_owner().name == "StageSelectActBtn_0"
		and GameData.snapshot_modern_campaign_progress() == pre_museum_snapshot
		and _read_text_file(GameData.save_path) == pre_museum_save_text,
		"Played Act 1 practice before reopening Act 2"
	)
	await _finish(main_node, negative_twin_data, encounter_data, progression_data, museum_data)


# =============================================================================
# GAMEPLAY REAL-INPUT DRIVERS (ZERO SHORTCUTS / ZERO DIRECT DAMAGE OR TELEPORT)
# =============================================================================

func _advance_cutscene_with_space(cutscene: Node) -> void:
	for _i in range(6):
		if not bool(cutscene.call("is_active")):
			return
		await _tap_key(KEY_SPACE, 32)
		await _step_process(3)


func _drive_right_to_locked_gate(game: Node, p: CharacterBody2D, target_x: float) -> float:
	var max_x := p.global_position.x
	var jump_hold := 0
	for _tick in range(600):
		if not is_instance_valid(p):
			break
		var px := p.global_position.x
		max_x = maxf(max_x, px)
		_set_key(KEY_D, true, 100)

		# Naturally jump/hover over plasma vent, or dash/jump past barrier & apes without shooting!
		var need_dash := false
		var need_jump := false
		var dash_cd := float(p.call("get_dash_cooldown"))
		var can_dash := dash_cd <= 0.0001 and not bool(p.get("is_dashing"))
		if px >= 620.0 and px <= 730.0 and can_dash:
			need_dash = true
		elif px >= 315.0 and px <= 515.0 and p.is_on_floor():
			need_jump = true
		elif px < target_x - 30.0:
			var nearest_ahead := _find_nearest_enemy_ahead(p)
			if nearest_ahead != null and absf(nearest_ahead.global_position.x - px) < 130.0:
				if can_dash:
					need_dash = true
				elif p.is_on_floor():
					need_jump = true
			elif can_dash and px > 820.0 and px < target_x - 160.0:
				need_dash = true

		if need_dash:
			_set_key(KEY_SHIFT, true)
			await _step_physics(1)
			_set_key(KEY_SHIFT, false)
			continue

		if need_jump:
			jump_hold = 18
		if jump_hold > 0:
			_set_key(KEY_SPACE, true, 32)
			jump_hold -= 1
		else:
			_set_key(KEY_SPACE, false, 32)

		await _step_physics(1)
		if px >= target_x and int(game.call("get_locked_gate_blocks")) > 0:
			# Hold against locked gate briefly to verify it never opens or advances
			await _step_physics(12)
			max_x = maxf(max_x, p.global_position.x)
			break

	_release_all_keys()
	await _step_physics(4)
	return max_x


func _perform_hover_encounter_beats(game: Node, p: CharacterBody2D) -> void:
	# Ensure grounded & fueled before Hover #1
	await _wait_grounded_and_defend(p, 95.0, false, 60)

	# Hover #1: Jump + Jetpack Hover rightward over Plasma Vent (exact canonical 0.45s hold!)
	_set_key(KEY_D, true, 100)
	_set_key(KEY_SPACE, true, 32)
	await _step_physics_unscaled(CANONICAL_HOVER_HOLD_FRAMES)
	_set_key(KEY_SPACE, false, 32)
	_set_key(KEY_D, false, 100)

	# Land cleanly on solid ground and recover fuel (>= 90%) while defending against any approaching ape
	for _t in range(180):
		_defend_against_close_enemies(p, 260.0)
		await _step_physics(1)
		var h_tel: Dictionary = (game.call("get_encounter_telemetry") as Dictionary).get("hover", {})
		if bool(h_tel.get("recovery", false)) and p.is_on_floor() and float(p.get("jet_fuel")) >= 95.0:
			break
	_release_aim_keys()

	# Keep Frodo inside the hover zone (x <= 600) for Hover #2 (Intentional Repeat!)
	if p.global_position.x > 595.0:
		await _move_player_to_x(game, p, 565.0, 18.0, true)
	await _wait_grounded_and_defend(p, 95.0, false, 45)

	# Hover #2 (Intentional Repeat): Execute second deliberate hover burst & land cleanly!
	_set_key(KEY_SPACE, true, 32)
	await _step_physics_unscaled(CANONICAL_HOVER_HOLD_FRAMES)
	_set_key(KEY_SPACE, false, 32)

	for _t in range(180):
		_defend_against_close_enemies(p, 260.0)
		await _step_physics(1)
		var h_tel2: Dictionary = (game.call("get_encounter_telemetry") as Dictionary).get("hover", {})
		if bool(h_tel2.get("post_repeat_controlled_state", false)):
			break
	_release_all_keys()


func _perform_wheelie_encounter_beats(game: Node, p: CharacterBody2D) -> void:
	# Position right at the start of the Wheelie Preview Lane (x ~ 622)
	await _move_player_to_x(game, p, 622.0, 16.0, true)
	await _wait_grounded_and_defend(p, 0.0, true, 90)

	# Face right briefly, then tap Shift for Wheelie Dash #1 across BARRIER_X (700)
	_set_key(KEY_D, true, 100)
	await _step_physics(2)
	_set_key(KEY_SHIFT, true)
	await _step_physics(2)
	_set_key(KEY_SHIFT, false)
	_set_key(KEY_D, false, 100)

	# Wait for Dash #1 to finish and cooldown (0.88s) to fully recover on solid ground
	for _t in range(210):
		if not bool(p.get("is_dashing")):
			_defend_against_close_enemies(p, 280.0)
		await _step_physics(1)
		var w_tel: Dictionary = (game.call("get_encounter_telemetry") as Dictionary).get("wheelie", {})
		if bool(w_tel.get("recovery", false)) and p.is_on_floor() and float(p.call("get_dash_cooldown")) <= 0.0001 and Engine.time_scale >= 0.99:
			break
	_release_aim_keys()

	# Keep Frodo inside the Wheelie Beat lane (x <= 800) before executing Wheelie Dash #2
	if p.global_position.x > 800.0:
		await _move_player_to_x(game, p, 775.0, 16.0, true)
		await _wait_grounded_and_defend(p, 0.0, true, 45)

	# Face left back across BARRIER_X (700) and execute Wheelie Dash #2 (Intentional Repeat!)
	_set_key(KEY_A, true, 97)
	await _step_physics_unscaled(3)
	_set_key(KEY_SHIFT, true)
	await _step_physics_unscaled(3)
	_set_key(KEY_SHIFT, false)
	_set_key(KEY_A, false, 97)

	# Stabilize on solid floor after Repeat Dash
	for _t in range(150):
		if not bool(p.get("is_dashing")):
			_defend_against_close_enemies(p, 260.0)
		await _step_physics(1)
		var w_tel2: Dictionary = (game.call("get_encounter_telemetry") as Dictionary).get("wheelie", {})
		if bool(w_tel2.get("post_repeat_controlled_state", false)):
			break
	_release_all_keys()


func _play_act1_objective_to_clear(game: Node, p: CharacterBody2D) -> Dictionary:
	var mid_boss_seen := false
	var jump_hold := 0
	var max_frames := 3000 # 50s cap at 60Hz

	for _frame in range(max_frames):
		if not is_instance_valid(p) or bool(game.get("_game_over")):
			break
		if bool(game.get("_mid_boss_alive")) or bool(game.get("_mid_boss_spawned")):
			mid_boss_seen = true
		if bool(game.call("is_stage_cleared")):
			break

		var px := p.global_position.x
		var py := p.global_position.y
		var dash_cd := float(p.call("get_dash_cooldown"))
		var target := _find_nearest_enemy(p)
		var danger_banana := _find_nearest_enemy_banana(game, p, 145.0)
		var pickup := _find_nearest_pickup(game, p, 260.0)

		var move_dir := 0
		var want_jump := false
		var want_dash := false

		# Dodge incoming bananas or very close apes via real Jump / Wheelie Dash
		if danger_banana != null and p.is_on_floor():
			want_jump = true
		if target != null:
			var dx := target.global_position.x - px
			var dist := absf(dx)
			if dist < 115.0:
				# Back off or dash through/away!
				move_dir = -1 if dx >= 0.0 else 1
				if px < 180.0:
					move_dir = 1
				elif px > 1920.0:
					move_dir = -1
				if dist < 85.0 and dash_cd <= 0.01:
					want_dash = true
				elif p.is_on_floor():
					want_jump = true
			elif dist < 185.0:
				move_dir = -1 if dx >= 0.0 else 1
				if px < 180.0:
					move_dir = 1
				elif px > 1920.0:
					move_dir = -1
			elif dist > 330.0:
				move_dir = 1 if dx >= 0.0 else -1
			elif pickup != null and dist > 200.0:
				move_dir = 1 if pickup.global_position.x > px else -1
			else:
				# Gently drift eastward while kiting so we are close to Exit Gate when cleared
				if px < 1350.0 and dx > 0.0:
					move_dir = 1
		elif pickup != null:
			move_dir = 1 if pickup.global_position.x > px + 14.0 else (-1 if pickup.global_position.x < px - 14.0 else 0)
		else:
			# Advance eastward across Act 1 between spawns (stay left of locked gate)
			if px < 1450.0:
				move_dir = 1
			elif px > 1650.0:
				move_dir = -1

		# Avoid standing on active plasma vent / barrier during combat
		if px >= 330.0 and px <= 550.0 and py > 340.0 and p.is_on_floor():
			want_jump = true
		if absf(px - 700.0) < 48.0 and dash_cd <= 0.01:
			want_dash = true

		_set_key(KEY_A, move_dir < 0, 97)
		_set_key(KEY_D, move_dir > 0, 100)

		if want_dash:
			_set_key(KEY_SHIFT, true)
		else:
			_set_key(KEY_SHIFT, false)

		if want_jump:
			jump_hold = 12
		if jump_hold > 0:
			_set_key(KEY_SPACE, true, 32)
			jump_hold -= 1
		else:
			_set_key(KEY_SPACE, false, 32)

		# Aim and shoot using ONLY ordinary arrow keys (shoot_left / shoot_right / shoot_up / shoot_down)!
		var aim_target: Node2D = target
		if danger_banana != null and (target == null or p.global_position.distance_to(danger_banana.global_position) < 130.0):
			aim_target = danger_banana
		if aim_target != null and is_instance_valid(aim_target):
			var rel := aim_target.global_position - (p.global_position + Vector2(0, -10))
			_set_key(KEY_RIGHT, rel.x > 30.0)
			_set_key(KEY_LEFT, rel.x < -30.0)
			_set_key(KEY_UP, rel.y < -60.0)
			_set_key(KEY_DOWN, rel.y > 70.0)
			if absf(rel.x) <= 30.0 and absf(rel.y) <= 60.0:
				_set_key(KEY_RIGHT, rel.x >= 0.0)
				_set_key(KEY_LEFT, rel.x < 0.0)
		else:
			_release_aim_keys()

		await _step_physics(1)
		if want_dash:
			_set_key(KEY_SHIFT, false)

	_release_all_keys()
	await _step_physics(6)
	return {
		"mid_boss_seen": mid_boss_seen,
		"stage_kills": GameData.stage_kills,
		"score": GameData.score,
		"bananas": GameData.bananas,
		"lives": GameData.lives,
	}


func _roll_to_unlocked_exit(game: Node, hud: Node, p: CharacterBody2D) -> bool:
	var jump_hold := 0
	for _t in range(600):
		if bool(hud.call("is_shop_open")):
			_release_all_keys()
			await _step_process(3)
			return true
		if not is_instance_valid(p):
			break
		_set_key(KEY_D, true, 100)
		var px := p.global_position.x
		var dash_cd := float(p.call("get_dash_cooldown"))
		var can_dash := dash_cd <= 0.0001 and not bool(p.get("is_dashing"))
		if px >= 315.0 and px <= 525.0 and p.is_on_floor():
			jump_hold = 16
		elif px >= 620.0 and px <= 730.0 and can_dash:
			_set_key(KEY_SHIFT, true)
			await _step_physics(1)
			_set_key(KEY_SHIFT, false)
			continue
		elif can_dash and px < float(game.call("get_exit_x")) - 120.0:
			_set_key(KEY_SHIFT, true)
			await _step_physics(1)
			_set_key(KEY_SHIFT, false)
			continue
		if jump_hold > 0:
			_set_key(KEY_SPACE, true, 32)
			jump_hold -= 1
		else:
			_set_key(KEY_SPACE, false, 32)
		await _step_physics(1)
	_release_all_keys()
	await _step_process(3)
	return bool(hud.call("is_shop_open"))


func _pause_and_return_to_menu(main_node: Node, hud: Node) -> bool:
	_release_all_keys()
	await _step_process(2)
	await _tap_key(KEY_ESCAPE)
	await _step_process(3)
	if not bool(hud.call("is_pause_open")):
		return false
	for _i in range(4):
		var f := get_viewport().gui_get_focus_owner()
		if f != null and f.name == "PauseMenuBtn":
			break
		await _tap_key(KEY_RIGHT)
		await _step_process(2)
	await _tap_key(KEY_ENTER)
	await _step_process(4)
	return main_node.get("_active_scene") == null


func _move_player_to_x(_game: Node, p: CharacterBody2D, target_x: float, tol: float, defend: bool) -> void:
	for _t in range(240):
		if not is_instance_valid(p):
			break
		var dx := target_x - p.global_position.x
		if absf(dx) <= tol:
			break
		_set_key(KEY_D, dx > 0.0, 100)
		_set_key(KEY_A, dx < 0.0, 97)
		if defend:
			_defend_against_close_enemies(p, 240.0)
		await _step_physics(1)
	_release_all_keys()
	await _step_physics(6)


func _wait_grounded_and_defend(p: CharacterBody2D, min_fuel: float, require_dash_ready: bool, max_ticks: int) -> void:
	for _t in range(max_ticks):
		if not is_instance_valid(p):
			break
		_defend_against_close_enemies(p, 240.0)
		await _step_physics(1)
		var fuel_ok := float(p.get("jet_fuel")) >= min_fuel
		var dash_ok := (not require_dash_ready) or (float(p.call("get_dash_cooldown")) <= 0.01)
		var no_very_close_enemy := true
		var ne := _find_nearest_enemy(p)
		if ne != null and absf(ne.global_position.x - p.global_position.x) < 170.0:
			no_very_close_enemy = false
		if p.is_on_floor() and not bool(p.get("is_dashing")) and fuel_ok and dash_ok and no_very_close_enemy and Engine.time_scale >= 0.99:
			break
	_release_aim_keys()


func _defend_against_close_enemies(p: CharacterBody2D, radius: float) -> void:
	var target := _find_nearest_enemy(p)
	if target != null and absf(target.global_position.x - p.global_position.x) <= radius:
		var rel := target.global_position - (p.global_position + Vector2(0, -10))
		_set_key(KEY_RIGHT, rel.x >= 0.0)
		_set_key(KEY_LEFT, rel.x < 0.0)
		_set_key(KEY_UP, rel.y < -60.0)
		_set_key(KEY_DOWN, false)
	else:
		_release_aim_keys()


func _find_nearest_enemy(p: CharacterBody2D) -> Node2D:
	var best: Node2D = null
	var best_d := 99999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is Node2D and is_instance_valid(n):
			var d := p.global_position.distance_to(n.global_position)
			if d < best_d:
				best_d = d
				best = n as Node2D
	return best


func _find_nearest_enemy_ahead(p: CharacterBody2D) -> Node2D:
	var best: Node2D = null
	var best_dx := 99999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is Node2D and is_instance_valid(n):
			var dx := (n as Node2D).global_position.x - p.global_position.x
			if dx > -20.0 and dx < best_dx:
				best_dx = dx
				best = n as Node2D
	return best


func _find_nearest_enemy_banana(game: Node, p: CharacterBody2D, max_dist: float) -> Node2D:
	var best: Node2D = null
	var best_d := max_dist
	for c in game.get_children():
		if c is Area2D and is_instance_valid(c) and (c as Area2D).collision_layer == 16:
			var d := p.global_position.distance_to((c as Node2D).global_position)
			if d < best_d:
				best_d = d
				best = c as Node2D
	return best


func _find_nearest_pickup(game: Node, p: CharacterBody2D, max_dist: float) -> Node2D:
	var best: Node2D = null
	var best_d := max_dist
	for c in game.get_children():
		if c is Area2D and is_instance_valid(c) and (c as Area2D).collision_layer == 32:
			var d := p.global_position.distance_to((c as Node2D).global_position)
			if d < best_d:
				best_d = d
				best = c as Node2D
	return best


func _has_weapon_crate(game: Node, expected_weapon_id: String) -> bool:
	for c in game.get_children():
		if c is Area2D and is_instance_valid(c) and (c as Area2D).collision_layer == 32:
			if str(c.get("kind")) == "weapon" and str(c.get("weapon_id")) == expected_weapon_id:
				return true
	return false


# =============================================================================
# ARTIFACT GENERATION & CLEAN EXIT
# =============================================================================

func _finish(main_node: Node, neg_twin: Dictionary, encounter: Dictionary, progression: Dictionary, museum: Dictionary) -> void:
	_finished = true
	_release_all_keys()
	main_node.call("_show_menu")
	await _step_process(3)

	var total := _results.size()
	var passed_count := total - _failed
	var all_passed := _failed == 0 and total > 0
	var elapsed_sec := snappedf(float(Time.get_ticks_msec() - _start_msec) / 1000.0, 0.01)

	if _receipt_dir != "":
		var receipt := {
			"issue": 6,
			"suite": "chapter_receipt_verifier",
			"passed": all_passed,
			"checks_passed": passed_count,
			"checks_total": total,
			"seed": GameData.deterministic_seed,
			"save_path": GameData.save_path,
			"playback_speed": 1.0,
			"wall_clock_sec": elapsed_sec,
			"total_physics_frames": _phys_frame,
			"timestamp_utc": Time.get_datetime_string_from_system(true),
			"scope_separation": {
				"boot_smoke_probe": "Separate (--smoke-test): fast scene boot probe only; does not verify playable chapter completion.",
				"playable_chapter_receipt": "This receipt (--verify-chapter): deterministic 1.0x real-input verification of Title -> Act 1 recoverable hover/wheelie encounter -> objective + mid-boss -> locked/unlocked exit gate -> Scrap Shop -> Act 2 -> isolated July 2000 Museum entry/return.",
				"human_fun_verdict": "Separate: requires human playtest judgment; automated pass does not substitute for subjective fun evaluation.",
				"historical_fidelity": "Separate: July 2000 archive preservation is isolated in Museum Mode and evaluated independently from 2026+ modern remake progression.",
			},
			"negative_twin": neg_twin,
			"encounter_hover_wheelie": encounter,
			"chapter_progression": progression,
			"museum_isolation": museum,
			"visual_captures": _visual_captures,
			"checks": _results,
		}
		_write_text_file(_receipt_dir.path_join("chapter_receipt.json"), JSON.stringify(receipt, "\t") + "\n")
		_write_text_file(_receipt_dir.path_join("chapter_receipt.md"), _format_markdown_receipt(receipt))

		var replay := {
			"issue": 6,
			"seed": GameData.deterministic_seed,
			"playback_speed": 1.0,
			"total_physics_frames": _phys_frame,
			"wall_clock_sec": elapsed_sec,
			"milestones": _milestones,
			"input_transitions": _replay_transitions,
		}
		_write_text_file(_receipt_dir.path_join("chapter_replay.json"), JSON.stringify(replay, "\t") + "\n")
		print("[CHAPTER-VERIFY] Wrote receipts & replay to: %s" % _receipt_dir)

	if all_passed:
		print("[CHAPTER-VERIFY] ALL CHECKS PASSED (%d/%d) in %.2fs!" % [passed_count, total, elapsed_sec])
		get_tree().quit(0)
	else:
		print("[CHAPTER-VERIFY] FAILED (%d/%d passed, %d failed) in %.2fs!" % [passed_count, total, _failed, elapsed_sec])
		get_tree().quit(1)


func _format_markdown_receipt(r: Dictionary) -> String:
	var lines: PackedStringArray = []
	lines.append("# Issue #6 — Playable Chapter Receipt")
	lines.append("")
	lines.append("- **Verdict:** %s (%d/%d checks passed)" % ["PASS" if bool(r["passed"]) else "FAIL", int(r["checks_passed"]), int(r["checks_total"])])
	lines.append("- **Seed:** `%s`" % str(r["seed"]))
	lines.append("- **Playback Speed:** `%.1fx` (wall-clock: `%.2fs`, physics frames: `%d`)" % [float(r["playback_speed"]), float(r["wall_clock_sec"]), int(r["total_physics_frames"])])
	lines.append("- **Timestamp (UTC):** `%s`" % str(r["timestamp_utc"]))
	lines.append("")
	lines.append("## Scope Separation")
	var scope: Dictionary = r["scope_separation"]
	lines.append("- **Boot Smoke Probe:** %s" % str(scope["boot_smoke_probe"]))
	lines.append("- **Playable Chapter Receipt:** %s" % str(scope["playable_chapter_receipt"]))
	lines.append("- **Human Fun Verdict:** %s" % str(scope["human_fun_verdict"]))
	lines.append("- **Historical Fidelity:** %s" % str(scope["historical_fidelity"]))
	lines.append("")
	lines.append("## Pass 1 — Negative Twin (Locked Exit Gate)")
	var nt: Dictionary = r["negative_twin"]
	lines.append("- Reached `x = %s` (exit `x = %s`) with `%s` kills: `stage_cleared = %s`, `locked_gate_blocks = %s`, `shop_opened = %s`, `stage_index = %s`" % [
		str(nt.get("reached_x", "")), str(nt.get("exit_x", "")), str(nt.get("stage_kills", "")),
		str(nt.get("stage_cleared", "")), str(nt.get("locked_gate_blocks", "")), str(nt.get("shop_opened", "")), str(nt.get("stage_index", ""))
	])
	lines.append("")
	lines.append("## Pass 2 — Act 1 Recoverable Hover & Wheelie Encounter")
	var enc: Dictionary = r["encounter_hover_wheelie"]
	var h: Dictionary = enc.get("hover", {})
	var w: Dictionary = enc.get("wheelie", {})
	lines.append("- **Hover Beat (`x = 340..540`):** cue=`%s`, first_use=`%s`, recovery=`%s`, repeat=`%s`, post_repeat_controlled=`%s`" % [
		str(h.get("anticipation_cue_visible", false)), str(h.get("first_intentional_use", false)),
		str(h.get("recovery", false)), str(h.get("intentional_repeat", false)), str(h.get("post_repeat_controlled_state", false))
	])
	lines.append("  - Preview Apex Y: `%s` (clearance `%spx`) vs Actual Apex Y: `%s` (clearance `%spx`), Error: `%spx`" % [
		str(h.get("preview_hover_apex_y", "")), str(h.get("preview_hover_clearance_px", "")),
		str(h.get("actual_hover_apex_y", "")), str(h.get("actual_hover_clearance_px", "")), str(h.get("hover_apex_error_px", ""))
	])
	lines.append("- **Wheelie Beat (`x = 580..820`):** cue=`%s`, first_use=`%s`, recovery=`%s`, repeat=`%s`, post_repeat_controlled=`%s`" % [
		str(w.get("anticipation_cue_visible", false)), str(w.get("first_intentional_use", false)),
		str(w.get("recovery", false)), str(w.get("intentional_repeat", false)), str(w.get("post_repeat_controlled_state", false))
	])
	lines.append("  - Preview Dash DX: `%spx` vs Actual Dash DX: `%spx`, Error: `%spx`" % [
		str(w.get("preview_dash_dx", "")), str(w.get("actual_dash_dx", "")), str(w.get("dash_dx_error_px", ""))
	])
	lines.append("")
	lines.append("## Pass 2 — Act 1 -> Scrap Shop -> Act 2 Progression")
	var pr: Dictionary = r["chapter_progression"]
	lines.append("- Loaded **%s: %s** (`stage_index = %s`), `score = %s`, `total_kills = %s`, `bananas = %s`, `shop_upgrade = %s`, `shotgun_crate = %s`, `checkpoint = %s`" % [
		str(pr.get("act2_stage_code", "")), str(pr.get("act2_stage_name", "")), str(pr.get("act2_stage_index", "")),
		str(pr.get("score", "")), str(pr.get("total_kills", "")), str(pr.get("bananas", "")),
		str(pr.get("shop_upgrade_purchased", "")), str(pr.get("shotgun_crate_present", "")), str(pr.get("checkpoint_stage_code", ""))
	])
	lines.append("")
	lines.append("## Pass 3 — Isolated July 2000 Museum Entry & Return")
	var ms: Dictionary = r["museum_isolation"]
	lines.append("- Plaque: `%s`" % str(ms.get("archive_plaque", "")))
	lines.append("- Live 2000 gameplay entered: `%s` (`%s` OG 20 FPS steps), exited cleanly via `Esc`: `%s`, modern campaign snapshot identical: `%s`, checkpoint file identical: `%s`" % [
		str(ms.get("entered_live_2000_mode", false)), str(ms.get("og_2000_steps_executed", 0)),
		str(ms.get("returned_to_title_via_esc", false)), str(ms.get("modern_snapshot_identical", false)), str(ms.get("checkpoint_file_identical", false))
	])
	lines.append("")
	lines.append("## Check Ledger")
	lines.append("| Check | Status | Detail |")
	lines.append("|---|---|---|")
	for c in _results:
		lines.append("| `%s` | **%s** | %s |" % [str(c["name"]), "PASS" if bool(c["passed"]) else "FAIL", str(c["detail"])])
	lines.append("")
	return "\n".join(lines) + "\n"


func _record(check_name: String, ok: bool, detail: String) -> void:
	_results.append({
		"name": check_name,
		"passed": ok,
		"detail": detail,
	})
	if ok:
		print("[CHAPTER-VERIFY] PASS %s: %s" % [check_name, detail])
	else:
		_failed += 1
		print("[CHAPTER-VERIFY] FAIL %s: %s" % [check_name, detail])


func _add_milestone(name_str: String, meta: Dictionary = {}) -> void:
	_milestones.append({
		"frame": _phys_frame,
		"elapsed_sec": snappedf(float(Time.get_ticks_msec() - _start_msec) / 1000.0, 0.01),
		"event": name_str,
		"meta": meta,
	})


func _maybe_capture_visual(filename: String) -> void:
	if not _capture_visuals or _receipt_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img != null:
		var out_path := _receipt_dir.path_join(filename)
		if img.save_png(out_path) == OK:
			_visual_captures.append(filename)


func _step_physics(count: int) -> void:
	for _i in range(count):
		await get_tree().physics_frame
		_phys_frame += 1


func _step_physics_unscaled(count: int) -> void:
	var done := 0
	var guard := 0
	while done < count and guard < count * 8:
		await get_tree().physics_frame
		_phys_frame += 1
		guard += 1
		if Engine.time_scale >= 0.99:
			done += 1


func _step_process(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _set_key(keycode: Key, pressed: bool, unicode_val: int = 0) -> void:
	var prev := bool(_held_keys.get(keycode, false))
	if prev == pressed:
		return
	_held_keys[keycode] = pressed
	_replay_transitions.append({
		"f": _phys_frame,
		"k": OS.get_keycode_string(keycode),
		"p": pressed,
	})
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.unicode = unicode_val
	ev.pressed = pressed
	ev.echo = false
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tap_key(keycode: Key, unicode_val: int = 0) -> void:
	_set_key(keycode, true, unicode_val)
	await get_tree().process_frame
	_set_key(keycode, false, unicode_val)


func _release_aim_keys() -> void:
	_set_key(KEY_LEFT, false)
	_set_key(KEY_RIGHT, false)
	_set_key(KEY_UP, false)
	_set_key(KEY_DOWN, false)


func _release_all_keys() -> void:
	for kc in _held_keys.keys():
		if bool(_held_keys[kc]):
			_set_key(kc as Key, false)


func _parse_args() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		var a := args[i]
		if a.begins_with("--receipt-dir="):
			_receipt_dir = a.substr("--receipt-dir=".length()).strip_edges()
		elif a == "--receipt-dir" and i + 1 < args.size():
			_receipt_dir = args[i + 1].strip_edges()
		elif a == "--capture-visuals":
			_capture_visuals = true


func _read_text_file(path: String) -> String:
	if path == "" or not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var txt := f.get_as_text()
	f.close()
	return txt


func _write_text_file(path: String, content: String) -> void:
	var dir_path := path.get_base_dir()
	if dir_path != "":
		DirAccess.make_dir_recursive_absolute(dir_path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(content)
		f.close()
