extends Node

## Cross-process Save-and-Reopen Verification Oracle (--verify-reopen).
## Boots a FRESH Godot process from Title against the persisted --save-path=...
## written by an earlier --verify-chapter process, verifies:
##   1. Persisted campaign unlocks (Act 2 unlocked, Act 1 cleared, high score, checkpoint)
##   2. Title screen & Stage Select reflect the persisted progress cleanly
##   3. Fresh negative Museum isolation check across process restart (zero save contamination)
##   4. Continue Campaign via ordinary UI input resumes directly into Act 2 with saved stats
##   5. Missing, corrupt-syntax, and malformed-value save recovery without crashes or errors
## Emits a machine-readable JSON receipt to --reopen-out=...

const WATCHDOG_TIMEOUT_SEC := 45.0

var _results: Array[Dictionary] = []
var _failed: int = 0
var _start_msec: int = 0
var _finished: bool = false
var _held_keys: Dictionary = {}
var _reopen_out: String = ""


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
		print("[REOPEN-VERIFY] FAIL watchdog_timeout: exceeded %.1fs wall-clock" % WATCHDOG_TIMEOUT_SEC)
		get_tree().quit(2)


func run(main_node: Node) -> void:
	print("[REOPEN-VERIFY] Starting cross-process save-and-reopen verifier...")
	_parse_args()

	SeatInput.unassign_seat(0)
	SeatInput.unassign_seat(1)

	await _step_process(5)

	var save_path := GameData.save_path
	var save_exists := save_path != "" and FileAccess.file_exists(save_path)
	var save_text_initial := _read_text_file(save_path)
	var save_sha256_initial := _sha256_text(save_text_initial)

	# 1. Save file loaded cleanly at fresh process boot
	_record(
		"reopen_save_file_loaded",
		save_exists and GameData.last_save_load_status == "ok" and save_text_initial.length() > 0,
		"path=%s status=%s bytes=%d" % [save_path, GameData.last_save_load_status, save_text_initial.length()]
	)

	# 2. Persisted campaign progress & unlocks in GameData
	var cp := GameData.campaign_checkpoint
	var cp_stage := int(cp.get("stage_index", -1))
	var cp_code := str(cp.get("stage_code", ""))
	var cp_name := str(cp.get("stage_name", ""))
	var cp_score := int(cp.get("score", 0))
	var cp_kills := int(cp.get("total_kills", 0))
	var cp_bananas := int(cp.get("bananas", 0))
	var cp_lives := int(cp.get("lives", 0))
	var act1_cleared := GameData.is_stage_cleared_persisted(0)
	var act2_unlocked := GameData.is_stage_unlocked_persisted(1)

	var persisted_summary := {
		"save_path": save_path,
		"save_load_status": GameData.last_save_load_status,
		"save_sha256": save_sha256_initial,
		"high_score": GameData.high_score,
		"best_combo": GameData.best_combo,
		"highest_unlocked_stage": GameData.highest_unlocked_stage,
		"cleared_stages": GameData.cleared_stages.duplicate(),
		"act1_cleared": act1_cleared,
		"act2_unlocked": act2_unlocked,
		"checkpoint_stage_index": cp_stage,
		"checkpoint_stage_code": cp_code,
		"checkpoint_stage_name": cp_name,
		"checkpoint_score": cp_score,
		"checkpoint_bananas": cp_bananas,
		"checkpoint_lives": cp_lives,
		"checkpoint_total_kills": cp_kills,
		"checkpoint_upgrades": cp.get("upgrades", []),
	}
	_record(
		"reopen_campaign_progress_persisted",
		act2_unlocked
		and act1_cleared
		and GameData.highest_unlocked_stage >= 1
		and GameData.high_score > 0
		and GameData.best_combo >= 1
		and cp_stage == 1
		and cp_code == "ACT 2"
		and cp_name == "THE DEEP ALIEN FOREST"
		and cp_score > 0
		and cp_kills >= 16,
		"highest=%d act1_cleared=%s hs=%d combo=%d cp=%s (%s) score=%d kills=%d" % [
			GameData.highest_unlocked_stage, str(act1_cleared), GameData.high_score, GameData.best_combo,
			cp_code, cp_name, cp_score, cp_kills
		]
	)

	# 3. Title screen UI reflects persisted campaign progress & clear Remake/Archive separation
	var menu_root := main_node.get("_menu_root") as Control
	var cont_btn := menu_root.find_child("ContinueCampaignBtn", true, false) as Button
	var campaign := menu_root.find_child("CampaignStartBtn", true, false) as Button
	var archive := menu_root.find_child("MuseumStartBtn", true, false) as Button
	var caption := main_node.get("_caption") as Label
	var cont_text := cont_btn.text + " " + str(cont_btn.get_node("Detail").text)
	var cont_vis := cont_btn.is_visible_in_tree()
	var prog_text := caption.text
	var focused := get_viewport().gui_get_focus_owner() == cont_btn
	await _tap_key(KEY_DOWN)
	await _step_process(2)
	var hs_text := caption.text
	var title_ui_ok: bool = (
		hs_text.contains(str(GameData.high_score))
		and prog_text.contains(str(GameData.campaign_checkpoint.stage_name))
		and prog_text.contains(str(GameData.campaign_checkpoint.score))
		and cont_vis and focused and cont_text.contains("ACT 2")
		and get_viewport().gui_get_focus_owner() == campaign and campaign.text == "NEW CAMPAIGN"
		and archive.is_visible_in_tree() and archive.get_node("Detail").text == "July 2000"
	)
	var title_ui_summary := {
		"high_score_label": hs_text,
		"campaign_progress_label": prog_text,
		"continue_button_visible": cont_vis,
		"continue_button_text": cont_text,
	}
	_record(
		"reopen_title_ui_reflects_progress",
		title_ui_ok,
		"hs='%s' progress='%s' continue_vis=%s continue='%s'" % [hs_text, prog_text, str(cont_vis), cont_text]
	)

	# 4. Stage Select reflects cleared Act 1 and unlocked Act 2 checkpoint via real UI input
	var stage_select_summary := {}
	var reached_stages_btn := await _focus_control_by_down("StageSelectBtn", 6)
	var act1_btn_text := ""
	var act2_btn_text := ""
	var returned_from_stages := false
	if reached_stages_btn:
		await _tap_key(KEY_ENTER)
		await _step_process(4)
		var sub_panel := main_node.get("_sub_panel") as Control
		var b_act1 := sub_panel.find_child("StageSelectActBtn_0", true, false) as Button if sub_panel != null else null
		var b_act2 := sub_panel.find_child("StageSelectActBtn_1", true, false) as Button if sub_panel != null else null
		act1_btn_text = b_act1.text + " " + str(b_act1.get_node("Detail").text)
		act2_btn_text = b_act2.text + " " + str(b_act2.get_node("Detail").text)
		var reached_back := await _focus_control_by_down("StageSelectBackBtn", 10)
		if reached_back:
			await _tap_key(KEY_ENTER)
			await _step_process(4)
		returned_from_stages = (sub_panel != null and not sub_panel.visible)
	stage_select_summary = {
		"nav_to_stage_select": reached_stages_btn,
		"act1_button_text": act1_btn_text,
		"act2_button_text": act2_btn_text,
		"returned_to_title": returned_from_stages,
	}
	_record(
		"reopen_stage_select_reflects_unlocks",
		reached_stages_btn
		and act1_btn_text.contains("Cleared")
		and GameData.is_stage_unlocked_persisted(1)
		and act2_btn_text.contains("Checkpoint")
		and returned_from_stages,
		"act1='%s' act2='%s' returned=%s" % [act1_btn_text, act2_btn_text, str(returned_from_stages)]
	)

	# 5. Fresh negative check: entering & playing July 2000 Museum in reopened process does NOT touch campaign save
	var pre_museum_snap_json := JSON.stringify(GameData.snapshot_persisted_campaign_state())
	var pre_museum_save_text := _read_text_file(save_path)
	var pre_museum_sha256 := _sha256_text(pre_museum_save_text)

	var reached_museum_btn := await _focus_control_by_down("MuseumStartBtn", 10)
	var museum_plaque := ""
	var museum_mode := -1
	var museum_steps := 0
	if reached_museum_btn:
		await _tap_key(KEY_ENTER)
		await _step_process(4)
		var museum: Node = main_node.get("_active_scene")
		if museum != null and museum.has_method("get_archive_plaque_text"):
			museum_plaque = str(museum.call("get_archive_plaque_text"))
			await _tap_key(KEY_SPACE, 32)
			await _step_process(3)
			await _tap_key(KEY_ENTER)
			await _step_process(3)
			museum_mode = int(museum.call("get_museum_mode"))
			_set_key(KEY_D, true, 100)
			_set_key(KEY_RIGHT, true)
			await _step_physics(40)
			_set_key(KEY_D, false, 100)
			_set_key(KEY_RIGHT, false)
			museum_steps = int(museum.call("get_steps_executed"))
			await _tap_key(KEY_ESCAPE)
			await _step_process(4)

	var back_on_title_after_museum := main_node.get("_active_scene") == null and bool((main_node.get("_menu_layer") as CanvasLayer).visible)
	var post_museum_snap_json := JSON.stringify(GameData.snapshot_persisted_campaign_state())
	var post_museum_save_text := _read_text_file(save_path)
	var post_museum_sha256 := _sha256_text(post_museum_save_text)
	var museum_snap_identical := (pre_museum_snap_json == post_museum_snap_json)
	var museum_file_identical := (pre_museum_save_text != "" and pre_museum_save_text == post_museum_save_text and pre_museum_sha256 == post_museum_sha256)

	var museum_reopen_summary := {
		"nav_to_museum": reached_museum_btn,
		"archive_plaque": museum_plaque,
		"entered_live_2000_mode": museum_mode == 2,
		"og_2000_steps_executed": museum_steps,
		"returned_to_title": back_on_title_after_museum,
		"persisted_snapshot_identical": museum_snap_identical,
		"save_file_identical": museum_file_identical,
		"pre_museum_save_sha256": pre_museum_sha256,
		"post_museum_save_sha256": post_museum_sha256,
	}
	_record(
		"reopen_museum_negative_save_isolation",
		reached_museum_btn
		and museum_plaque.contains("HISTORICAL ORIGINAL ARCHIVE")
		and museum_mode == 2
		and museum_steps >= 8
		and back_on_title_after_museum
		and museum_snap_identical
		and museum_file_identical,
		"mode=%d steps=%d back=%s snap_same=%s file_same=%s" % [
			museum_mode, museum_steps, str(back_on_title_after_museum), str(museum_snap_identical), str(museum_file_identical)
		]
	)

	# 6. Activate Continue Campaign via ordinary UI input -> loads Act 2 with persisted checkpoint stats
	var reached_continue := await _focus_control_by_down("ContinueCampaignBtn", 10)
	var resumed_stage_idx := -1
	var resumed_stage_name := ""
	var resumed_score := 0
	var resumed_kills := 0
	var resumed_shotgun_crate := false
	var resumed_returned := false
	if reached_continue:
		await _tap_key(KEY_ENTER)
		await _tap_key(KEY_ENTER)
		await _step_process(6)
		var g2: Node = main_node.get("_active_scene")
		var h2: Node = g2.get("_hud") if g2 != null else null
		if g2 != null and h2 != null:
			var st := GameData.get_current_stage()
			resumed_stage_idx = GameData.stage_index
			resumed_stage_name = str(st["name"])
			resumed_score = GameData.score
			resumed_kills = GameData.total_kills
			resumed_shotgun_crate = _has_weapon_crate(g2, "shotgun")
			resumed_returned = await _pause_and_return_to_menu(main_node, h2)

	var continue_summary := {
		"nav_to_continue": reached_continue,
		"resumed_stage_index": resumed_stage_idx,
		"resumed_stage_name": resumed_stage_name,
		"resumed_score": resumed_score,
		"resumed_total_kills": resumed_kills,
		"shotgun_crate_present": resumed_shotgun_crate,
		"returned_to_title": resumed_returned,
	}
	_record(
		"reopen_continue_campaign_loads_act2",
		reached_continue
		and resumed_stage_idx == 1
		and resumed_stage_name == "THE DEEP ALIEN FOREST"
		and resumed_score == cp_score
		and resumed_kills == cp_kills
		and GameData.bananas == cp_bananas and GameData.lives == cp_lives
		and GameData.campaign_checkpoint.upgrades == cp.upgrades
		and GameData.campaign_checkpoint.unlocked_weapons == cp.unlocked_weapons
		and resumed_shotgun_crate
		and resumed_returned,
		"stage=%d (%s) score=%d/%d kills=%d/%d shotgun=%s back=%s" % [
			resumed_stage_idx, resumed_stage_name, resumed_score, cp_score, resumed_kills, cp_kills,
			str(resumed_shotgun_crate), str(resumed_returned)
		]
	)

	await _verify_together(main_node)

	# 7. Missing, corrupt-syntax, and malformed-value save recovery checks (isolated scratch files)
	var scratch_base := save_path.get_base_dir()
	if scratch_base == "":
		scratch_base = "."
	scratch_base = scratch_base.path_join(Crypto.new().generate_random_bytes(16).hex_encode())
	if DirAccess.make_dir_absolute(scratch_base) != OK:
		printerr("Could not reserve a private verifier directory.")
		get_tree().quit(1)
		return
	var missing_path := scratch_base.path_join("_reopen_probe_missing.cfg")
	var corrupt_path := scratch_base.path_join("_reopen_probe_corrupt.cfg")
	var malformed_path := scratch_base.path_join("_reopen_probe_malformed.cfg")

	var missing_res := GameData.parse_save_from_path(missing_path)
	_write_text_file(corrupt_path, "{{{NOT_VALID_INI_DATA!!!\n@@@\n")
	var corrupt_res := GameData.parse_save_from_path(corrupt_path)

	var malformed_ini := "\n".join([
		"[stats]",
		"high_score=-999",
		"best_combo=-5",
		"discovered_lore=\"not_an_array\"",
		"[settings]",
		"shake_intensity=9.5",
		"audio_pack=\"bogus_pack\"",
		"sfx_volume=-2.0",
		"music_volume=4.0",
		"[campaign]",
		"highest_unlocked_stage=999",
		"cleared_stages=\"not_an_array\"",
		"[campaign_checkpoint]",
		"stage_index=-42",
		"score=-10",
		"lives=0",
		"unlocked_weapons=\"bad\"",
		"upgrades=\"bad\"",
		"",
	])
	_write_text_file(malformed_path, malformed_ini)
	var malformed_res := GameData.parse_save_from_path(malformed_path)

	_remove_file_if_exists(corrupt_path)
	_remove_file_if_exists(malformed_path)
	DirAccess.remove_absolute(scratch_base)

	var malformed_cp: Dictionary = malformed_res.get("campaign_checkpoint", {})
	var sanitized_fields: Array = malformed_res.get("sanitized_fields", [])
	var recovery_ok := (
		str(missing_res.get("status", "")) == "missing"
		and int(missing_res.get("high_score", -1)) == 0
		and str(corrupt_res.get("status", "")) == "corrupt_syntax"
		and int(corrupt_res.get("high_score", -1)) == 0
		and str(malformed_res.get("status", "")) == "ok"
		and int(malformed_res.get("high_score", -1)) == 0
		and int(malformed_res.get("best_combo", -1)) == 0
		and str(malformed_res.get("audio_pack", "")) == "deluxe"
		and float(malformed_res.get("shake_intensity", -1.0)) <= 1.0
		and int(malformed_res.get("highest_unlocked_stage", -1)) == GameData.STAGES.size() - 1
		and int(malformed_cp.get("stage_index", -1)) == 0
		and int(malformed_cp.get("lives", 0)) >= 1
		and sanitized_fields.size() >= 6
	)
	var recovery_summary := {
		"missing_status": str(missing_res.get("status", "")),
		"corrupt_status": str(corrupt_res.get("status", "")),
		"malformed_status": str(malformed_res.get("status", "")),
		"malformed_sanitized_fields": sanitized_fields,
	}
	_record(
		"reopen_missing_corrupt_malformed_recovery",
		recovery_ok,
		"missing=%s corrupt=%s malformed=%s sanitized=%d" % [
			str(missing_res.get("status", "")), str(corrupt_res.get("status", "")),
			str(malformed_res.get("status", "")), sanitized_fields.size()
		]
	)

	await _finish(main_node, persisted_summary, title_ui_summary, stage_select_summary, museum_reopen_summary, continue_summary, recovery_summary)


func _finish(
	main_node: Node,
	persisted: Dictionary,
	title_ui: Dictionary,
	stage_select: Dictionary,
	museum_reopen: Dictionary,
	continue_res: Dictionary,
	recovery: Dictionary
) -> void:
	_finished = true
	_release_all_keys()
	main_node.call("_show_menu")
	await _step_process(3)

	var total := _results.size()
	var passed_count := total - _failed
	var all_passed := _failed == 0 and total > 0
	var elapsed_sec := snappedf(float(Time.get_ticks_msec() - _start_msec) / 1000.0, 0.01)

	if _reopen_out != "":
		var receipt := {
			"issue": 7,
			"suite": "reopen_verifier",
			"passed": all_passed,
			"checks_passed": passed_count,
			"checks_total": total,
			"wall_clock_sec": elapsed_sec,
			"timestamp_utc": Time.get_datetime_string_from_system(true),
			"persisted_campaign": persisted,
			"title_ui": title_ui,
			"stage_select": stage_select,
			"museum_reopen_isolation": museum_reopen,
			"continue_campaign": continue_res,
			"save_recovery": recovery,
			"checks": _results,
		}
		_write_text_file(_reopen_out, JSON.stringify(receipt, "\t") + "\n")
		print("[REOPEN-VERIFY] Wrote receipt to: %s" % _reopen_out)

	if all_passed:
		print("[REOPEN-VERIFY] ALL CHECKS PASSED (%d/%d) in %.2fs!" % [passed_count, total, elapsed_sec])
		get_tree().quit(0)
	else:
		print("[REOPEN-VERIFY] FAILED (%d/%d passed, %d failed) in %.2fs!" % [passed_count, total, _failed, elapsed_sec])
		get_tree().quit(1)


func _verify_together(main: Node) -> void:
	var cp := GameData.campaign_checkpoint.duplicate(true)
	await _tap_key(KEY_ENTER)
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_ENTER)
	await _step_process(5)
	var game: Node = main.get("_active_scene")
	var ok := GameData.coop_mode and game != null and game.get("_player2") != null
	if ok:
		var first: Node2D = game.get("_player")
		var second: Node2D = game.get("_player2")
		var starts := Vector2(first.position.x, second.position.x)
		_set_key(KEY_D, true)
		_set_key(KEY_L, true)
		_set_key(KEY_I, true)
		await _step_physics(44)
		var hud: Node = game.get("_hud")
		var fuel: ProgressBar = hud.get("_partner_jet")
		var first_fuel: ProgressBar = hud.get("_jet_bar")
		var second_hp: ProgressBar = hud.get("_partner_hp")
		_record("independent_gauges", fuel.value < first_fuel.value
			and second_hp.value == GameData.p2_health, "P2 hover drains only P2's gauge.")
		_release_all_keys()
		ok = first.position.x > starts.x and second.position.x > starts.y
		ok = ok and GameData.score == cp.score and GameData.stage_index == cp.stage_index
		ok = ok and GameData.campaign_checkpoint == cp
		var back := await _pause_and_return_to_menu(main, game.get("_hud"))
		ok = ok and back
	_record("reopen_together", ok, "Both seats move and pause from the same Act 2 checkpoint.")


func _focus_control_by_down(target_name: String, max_steps: int) -> bool:
	for _i in range(max_steps):
		var cur_f := get_viewport().gui_get_focus_owner()
		if cur_f != null and cur_f.name == target_name:
			return true
		await _tap_key(KEY_DOWN)
		await _step_process(2)
	var final_f := get_viewport().gui_get_focus_owner()
	return final_f != null and final_f.name == target_name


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


func _has_weapon_crate(game: Node, expected_weapon_id: String) -> bool:
	for c in game.get_children():
		if c is Area2D and is_instance_valid(c) and (c as Area2D).collision_layer == 32:
			if str(c.get("kind")) == "weapon" and str(c.get("weapon_id")) == expected_weapon_id:
				return true
	return false


func _record(check_name: String, ok: bool, detail: String) -> void:
	_results.append({
		"name": check_name,
		"passed": ok,
		"detail": detail,
	})
	if ok:
		print("[REOPEN-VERIFY] PASS %s: %s" % [check_name, detail])
	else:
		_failed += 1
		print("[REOPEN-VERIFY] FAIL %s: %s" % [check_name, detail])


func _step_physics(count: int) -> void:
	for _i in range(count):
		await get_tree().physics_frame


func _step_process(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _set_key(keycode: Key, pressed: bool, unicode_val: int = 0) -> void:
	var prev := bool(_held_keys.get(keycode, false))
	if prev == pressed:
		return
	_held_keys[keycode] = pressed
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


func _release_all_keys() -> void:
	for kc in _held_keys.keys():
		if bool(_held_keys[kc]):
			_set_key(kc as Key, false)


func _parse_args() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		var a := args[i]
		if a.begins_with("--reopen-out="):
			_reopen_out = a.substr("--reopen-out=".length()).strip_edges()
		elif a == "--reopen-out" and i + 1 < args.size():
			_reopen_out = args[i + 1].strip_edges()


func _sha256_text(content: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(content.to_utf8_buffer())
	return ctx.finish().hex_encode()


func _read_text_file(path: String) -> String:
	if path == "" or not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var txt := f.get_as_text()
	f.close()
	return txt


func _ensure_parent_dir(file_path: String) -> void:
	if file_path.begins_with("user://") or file_path.begins_with("res://"):
		return
	var dir_path := file_path.get_base_dir()
	if dir_path == "" or dir_path == ".":
		return
	if file_path.is_absolute_path():
		DirAccess.make_dir_recursive_absolute(dir_path)
	else:
		var cwd := DirAccess.open(".")
		if cwd != null:
			cwd.make_dir_recursive(dir_path)


func _write_text_file(path: String, content: String) -> void:
	_ensure_parent_dir(path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(content)
		f.close()


func _remove_file_if_exists(path: String) -> void:
	if path == "" or not FileAccess.file_exists(path):
		return
	if path.begins_with("user://") or path.begins_with("res://"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	elif path.is_absolute_path():
		DirAccess.remove_absolute(path)
	else:
		var cwd := DirAccess.open(".")
		if cwd != null:
			cwd.remove(path)
