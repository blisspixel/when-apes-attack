extends SceneTree

## Verify Issue #22 (PlaytestNote offline Markdown exporter + safety guards),
## Issue #23 (PadDiagnostics live seat/deadzone/unassigned-pad monitor),
## and Issue #24 (HudLayoutAudit viewport bounds & zero overlap checks) (0.14.0).

const Note := preload("res://scripts/autoload/playtest_note.gd")
const Audit := preload("res://scripts/ui/hud_layout_audit.gd")

var _data: Node
var _seat: Node
var _juice: Node
var _main: Node
var _failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("[TOOLS] Timed out")
		quit(2)
	)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("[TOOLS] ", "PASS " if ok else "FAIL ", label)
	_failed = _failed or not ok


func _test_playtest_note_exporter() -> void:
	_data.reset_run(0, false, false)
	_data.act_elapsed = 45.0
	_data.act_parries = 2
	_data.act_close_calls = 1
	_data.act_sockets = 1
	_data.act_team_assists = 1
	_seat.assign_seat_device(0, 4, true)
	var md: String = Note.build_markdown()
	var version := str(ProjectSettings.get_setting("application/config/version", "dev"))
	var home_env := OS.get_environment("USERPROFILE")
	var no_leak := home_env.is_empty() or not md.contains(home_env)
	_check(
		md.contains(version)
		and md.contains("PAD #4")
		and (md.contains("RANK") or md.contains("**`S`**"))
		and no_leak,
		"PlaytestNote Markdown captures version, seats, Rank S scorecard, and zero home-path leak"
	)

	var before: Dictionary = _data.snapshot_persisted_campaign_state()
	var out_path := str(_data.save_path).get_base_dir().path_join("playtest_session_verify.md")
	var res: Dictionary = Note.export_to_path(out_path)
	var exists := FileAccess.file_exists(out_path)
	if exists:
		DirAccess.remove_absolute(out_path)
	_check(
		bool(res.get("ok", false))
		and exists
		and int(res.get("bytes", 0)) > 150
		and _data.snapshot_persisted_campaign_state() == before,
		"PlaytestNote writes offline Markdown receipt safely without touching campaign saves"
	)

	var esc_res: Dictionary = Note.export_to_path("../escape_note.md")
	var save_res: Dictionary = Note.export_to_path(_data.save_path)
	_check(
		not bool(esc_res.get("ok", false)) and not bool(save_res.get("ok", false)),
		"PlaytestNote blocks traversal paths and refuses to overwrite save_path"
	)

	var url: String = Note.build_issue_url(md)
	var no_url_leak := home_env.is_empty() or not url.contains(home_env.uri_encode())
	var home_posix := OS.get_environment("HOME")
	if not home_posix.is_empty() and url.contains(home_posix.uri_encode()):
		no_url_leak = false
	_check(
		url.begins_with("https://github.com/blisspixel/when-apes-attack/issues/new?")
		and url.contains("template=playtest.yml")
		and not url.contains("labels=")
		and url.length() <= 6000
		and no_url_leak,
		"PlaytestNote issue URL targets playtest.yml without labels, leaks, or overflow (%d chars)" % url.length()
	)


func _test_pad_diagnostics_and_menu_layouts() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	_seat.assign_seat_device(0, 4, true)
	_seat.assign_seat_device(1, 7, true)
	_data.stick_profile = 0

	_main._open_controls()
	await process_frame
	var ctrl_audit: Dictionary = Audit.audit_menu_panel(_main._sub_panel)
	if not bool(ctrl_audit["ok"]):
		print("[TOOLS] Controls audit errors: ", ctrl_audit["errors"])

	_main._open_pad_diagnostics()
	await process_frame
	var diag: Node = _main._sub_panel.find_child("PadDiagnosticsView", true, false)
	var snap0: Dictionary = diag.call("get_diagnostics_snapshot", [4, 7, 9]) if diag != null else {}
	var diag_audit: Dictionary = Audit.audit_menu_panel(_main._sub_panel)
	_check(
		diag != null
		and int(snap0.get("p1_device", -1)) == 4
		and int(snap0.get("p2_device", -1)) == 7
		and snap0.get("unassigned_devices", []) == [9],
		"PadDiagnostics inside Controls reports P1=#4, P2=#7, and unassigned Pad #9"
	)

	_main._cycle_pad_diag_deadzone()
	var snap1: Dictionary = diag.call("get_diagnostics_snapshot", [4, 7])
	_main._cycle_pad_diag_deadzone()
	var snap2: Dictionary = diag.call("get_diagnostics_snapshot", [4, 7])
	_check(
		is_equal_approx(float(snap0.get("move_deadzone", 0.0)), 0.12)
		and is_equal_approx(float(snap1.get("move_deadzone", 0.0)), 0.22)
		and is_equal_approx(float(snap2.get("move_deadzone", 0.0)), 0.35)
		and is_equal_approx(float(snap2.get("aim_deadzone", 0.0)), 0.48),
		"Cycling deadzone profile updates MOVE_ZONES and AIM_ZONES thresholds"
	)

	_main._open_playtest_note()
	await process_frame
	var note_audit: Dictionary = Audit.audit_menu_panel(_main._sub_panel)
	var has_note_btns := (
		_main._sub_panel.find_child("CopyNoteBtn", true, false) != null
		and _main._sub_panel.find_child("SendFeedbackBtn", true, false) != null
	)
	_main._open_arcade()
	await process_frame
	var arcade_audit: Dictionary = Audit.audit_menu_panel(_main._sub_panel)
	load("res://scripts/ui/field_tests.gd").trials(_main)
	await process_frame
	var trials_audit: Dictionary = Audit.audit_menu_panel(_main._sub_panel)
	if not bool(trials_audit["ok"]):
		print("[TOOLS] Field trials audit errors: ", trials_audit["errors"])
	_main._open_settings()
	await process_frame
	var sett_audit: Dictionary = Audit.audit_menu_panel(_main._sub_panel)
	_check(
		has_note_btns
		and bool(ctrl_audit["ok"])
		and bool(diag_audit["ok"])
		and bool(note_audit["ok"])
		and bool(arcade_audit["ok"])
		and bool(trials_audit["ok"])
		and bool(sett_audit["ok"]),
		"Controls (%d), PadDiag (%d), Note (%d), Arcade (%d), Trials (%d), and Settings (%d) pass 960x540 layout bounds" % [
			int(ctrl_audit["checked"]),
			int(diag_audit["checked"]),
			int(note_audit["checked"]),
			int(arcade_audit["checked"]),
			int(trials_audit["checked"]),
			int(sett_audit["checked"]),
		]
	)

	_data.stick_profile = 1
	_main.free()
	_main = null
	_juice.reset()


func _test_hud_and_shop_layout_audit() -> void:
	_data.reset_run(0, false, false)
	_data.sfx_volume = 0.0
	_data.music_volume = 0.0
	_data.combo = 14
	var hud := CanvasLayer.new()
	hud.set_script(load("res://scripts/ui/hud.gd"))
	root.add_child(hud)
	await process_frame
	hud.update_boss_bar(500.0, 950.0, 2)
	hud.show_lore_toast("LORE", "A compact 960x540 telemetry check.")
	hud._on_combo_changed(14, "S")
	await process_frame
	var solo_res: Dictionary = Audit.audit_hud(hud)
	if not bool(solo_res["ok"]):
		print("[TOOLS] Solo HUD audit errors: ", solo_res["errors"])
	_check(
		bool(solo_res["ok"]) and int(solo_res["checked"]) >= 5,
		"Solo HUD passes non-overlap & bounds check with Boss, Lore, Mute, Combo, and Badge (%d)" % int(solo_res["checked"])
	)
	if hud._lore_tween != null and is_instance_valid(hud._lore_tween):
		hud._lore_tween.kill()
	hud.free()

	_data.reset_run(0, false, true)
	_data.sfx_volume = 0.0
	_data.music_volume = 0.0
	var coop_hud := CanvasLayer.new()
	coop_hud.set_script(load("res://scripts/ui/hud.gd"))
	root.add_child(coop_hud)
	await process_frame
	coop_hud.update_named_boss_bar("VINE-STALKER MECHA-CHIMP", 220.0, 340.0)
	coop_hud.set_objective("ACT 1 · ROLL TO EXIT >>>", true)
	coop_hud._on_combo_changed(8, "A")
	await process_frame
	var coop_res: Dictionary = Audit.audit_hud(coop_hud)
	if not bool(coop_res["ok"]):
		print("[TOOLS] Co-op HUD audit errors: ", coop_res["errors"])
	_check(
		bool(coop_res["ok"]) and int(coop_res["checked"]) >= 5,
		"Co-Op HUD passes non-overlap & bounds check with Mid-Boss, Mute, Combo, and Go-Right (%d)" % int(coop_res["checked"])
	)

	coop_hud._shop_bought.append({"id": "twin_jet", "prev_hp": 100, "prev_p2_hp": 100})
	coop_hud.open_shop()
	await process_frame
	var shop_res: Dictionary = Audit.audit_menu_panel(coop_hud._shop_panel)
	if not bool(shop_res["ok"]):
		print("[TOOLS] Shop audit errors: ", shop_res["errors"])
	_check(
		bool(shop_res["ok"]) and int(shop_res["checked"]) >= 4,
		"Scrap Shop with Act Receipt & Undo passes button non-overlap & bounds check (%d)" % int(shop_res["checked"])
	)
	coop_hud.free()

	_data.sfx_volume = 1.0
	_data.music_volume = 0.8

	var neg_overlap := not bool(Audit.rects_disjoint(Rect2(10, 10, 80, 30), Rect2(50, 20, 80, 30)))
	var neg_bounds := not bool(Audit.rect_fits_viewport(Rect2(900, 10, 100, 40), Vector2(960, 540)))
	_check(neg_overlap and neg_bounds, "HudLayoutAudit negative check catches overlaps and viewport clipping")


func _test_delivery_save_isolation() -> void:
	# Issue #10: empty profile gains no save file, existing save stays byte-for-byte identical.
	var empty_path := str(_data.save_path)
	var delivery: Node = load("res://scripts/modes/special_delivery.gd").new()
	delivery.coop_mode = false
	delivery.trial = 1
	root.add_child(delivery)
	for _i in range(4):
		await physics_frame
	delivery.free()
	var empty_clean := not FileAccess.file_exists(empty_path)

	_data.reset_run(1, false, false)
	_data.score = 1234
	_data.save_campaign_checkpoint()
	var before_bytes := FileAccess.get_file_as_bytes(empty_path)
	var delivery2: Node = load("res://scripts/modes/special_delivery.gd").new()
	delivery2.coop_mode = true
	delivery2.trial = 2
	root.add_child(delivery2)
	for _i in range(4):
		await physics_frame
	delivery2.free()
	var after_bytes := FileAccess.get_file_as_bytes(empty_path)
	if FileAccess.file_exists(empty_path):
		DirAccess.remove_absolute(empty_path)
	if FileAccess.file_exists(empty_path + ".bak"):
		DirAccess.remove_absolute(empty_path + ".bak")
	_check(
		empty_clean and not before_bytes.is_empty() and before_bytes == after_bytes,
		"Special Delivery leaves empty profile clean and existing campaign save byte-identical"
	)


func _run() -> void:
	_data = root.get_node("GameData")
	_seat = root.get_node("SeatInput")
	_juice = root.get_node("Juice")
	if _data.is_player_save() or FileAccess.file_exists(_data.save_path):
		printerr("[TOOLS] Supply a scratch --save-path")
		quit(2)
		return
	_test_playtest_note_exporter()
	await _test_delivery_save_isolation()
	await _test_pad_diagnostics_and_menu_layouts()
	await _test_hud_and_shop_layout_audit()
	_seat.unassign_seat(0)
	_seat.unassign_seat(1)
	_seat.clear_all_states()
	if not _failed:
		print("[TOOLS] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
