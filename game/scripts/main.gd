extends Node

## Root controller for WHEN APES ATTACK (2026+ Edition):
##   - Animated MS-Paint-Punk Title & Main Menu
##   - Stage Select (All 6 Acts of Planet Simia-9)
##   - 2026+ Deluxe Campaign & Endless Bananalator Horde
##   - Bonus 2000 Camp Museum Mode (original July 28, 2000 game)
##   - Controls & Original July 2000 Credits Viewer
##   - Global CRT Scanline Post-FX + Secret "ANDREW DID NOTHING" Easter Egg!

var _active_scene: Node = null
var _menu_layer: CanvasLayer
var _menu_root: Control
var _sub_panel: Control
var _hint_lbl: Label
var _play_btn: Button
var _coop_btn: Button
var _continue_btn: Button
var _stages_btn: Button
var _modes_btn: Button
var _progress_lbl: Label
var _crt_btn: Button
var _ost_btn: Button
var _sfx_btn: Button
var _crt_rect: ColorRect
var _crt_mat: ShaderMaterial
var _andrew_overlay: TextureRect
var _andrew_badge: Label
var _typed_secret: String = ""

var _deluxe_script := preload("res://scripts/modes/deluxe_game.gd")
var _museum_script := preload("res://scripts/modes/classic_museum.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if ("--verify-chapter" in args or "--verify-reopen" in args) and GameData.is_player_save():
		printerr("Supply a scratch --save-path outside the player profile.")
		get_tree().quit(2)
		return
	_build_menu_ui()
	_build_global_fx_layer()
	GameData.andrew_mode_triggered.connect(_on_andrew_mode)
	GameData.input_device_changed.connect(_update_hint_strip)
	GameData.settings_changed.connect(func() -> void:
		_crt_mat.set_shader_parameter("enabled", GameData.crt_enabled)
	)
	_show_menu()
	if "--smoke-test" in OS.get_cmdline_user_args():
		call_deferred("_run_smoke_test")
	elif "--verify-coop" in OS.get_cmdline_user_args():
		call_deferred("_run_coop_verifier")
	elif "--verify-chapter" in OS.get_cmdline_user_args():
		call_deferred("_run_chapter_verifier")
	elif "--verify-reopen" in OS.get_cmdline_user_args():
		call_deferred("_run_reopen_verifier")
	elif "--verify-delivery" in OS.get_cmdline_user_args():
		call_deferred("_run_delivery_verifier")
	elif "--verify-cup" in OS.get_cmdline_user_args():
		call_deferred("_run_cup_verifier")
	elif "--verify-reentry" in OS.get_cmdline_user_args():
		call_deferred("_run_reentry_verifier")
	elif "--capture-screenshots" in OS.get_cmdline_user_args():
		call_deferred("_run_screenshot_capture")


func _run_coop_verifier() -> void:
	var verifier := Node.new()
	verifier.set_script(load("res://scripts/tests/coop_ownership_verifier.gd"))
	add_child(verifier)
	verifier.call("run", self)


func _run_chapter_verifier() -> void:
	var verifier := Node.new()
	verifier.set_script(load("res://scripts/tests/chapter_receipt_verifier.gd"))
	add_child(verifier)
	verifier.call("run", self)


func _run_reopen_verifier() -> void:
	var verifier := Node.new()
	verifier.set_script(load("res://scripts/tests/reopen_verifier.gd"))
	add_child(verifier)
	verifier.call("run", self)


func _run_delivery_verifier() -> void:
	var verifier := Node.new()
	verifier.set_script(load("res://scripts/tests/special_delivery_verifier.gd"))
	add_child(verifier)
	verifier.call("run", self)


func _run_cup_verifier() -> void:
	var verifier := Node.new()
	verifier.set_script(load("res://scripts/tests/tree_cup_verifier.gd"))
	add_child(verifier)
	verifier.call("run", self)


func _run_reentry_verifier() -> void:
	var verifier := Node.new()
	verifier.set_script(load("res://scripts/tests/reentry_verifier.gd"))
	add_child(verifier)
	verifier.call("run", self)


func _run_screenshot_capture() -> void:
	var out_dir := ProjectSettings.globalize_path("res://../docs/screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)

	# 1. Title Menu
	for _i in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("01-title-menu.png"))

	# 2. Act 1: Monkey Jungle gameplay
	_start_deluxe(0, false)
	var g1 := _active_scene
	g1.get("_hud").get("_intro_panel").visible = false
	g1.call("_spawn_enemy", Vector2(480, 350))
	g1.call("_spawn_enemy", Vector2(640, 290))
	for _i in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("02-act1-jungle.png"))

	# 3. Act 4: Inside the Banana Plant (Bananalator 336!)
	_show_menu()
	_start_deluxe(3, false)
	var g4 := _active_scene
	g4.get("_hud").get("_intro_panel").visible = false
	GameData.unlock_all_weapons()
	GameData.select_weapon("lasergun")
	var p4: Node2D = g4.get("_player")
	p4.global_position = Vector2(1040, 360)
	g4.get("_camera").global_position = Vector2(1200, 270)
	g4.get("_camera").reset_smoothing()
	g4.call("_spawn_enemy", Vector2(1420, 350))
	g4.call("_spawn_enemy", Vector2(1540, 340))
	for _i in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("03-act4-banana-plant.png"))

	# 4. Final Act: Space Banana Citadel Boss (KING BANANALATOR!)
	_show_menu()
	_start_deluxe(5, false, false)
	var g5 := _active_scene
	g5.get("_hud").get("_intro_panel").visible = false
	var p5: Node2D = g5.get("_player")
	p5.global_position = Vector2(360, 355)
	var boss_nodes := get_tree().get_nodes_in_group("boss")
	if not boss_nodes.is_empty():
		(boss_nodes[0] as Node2D).global_position = Vector2(820, 310)
	g5.get("_camera").global_position = Vector2(590, 270)
	g5.get("_camera").reset_smoothing()
	for _i in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("04-act5-boss.png"))

	# 5. Local 2-Player Couch Co-Op vs Cyber-Ape Hover-Tank Mid-Boss!
	_show_menu()
	_start_deluxe(2, false, true)
	var gc := _active_scene
	gc.get("_hud").get("_intro_panel").visible = false
	GameData.unlock_all_weapons()
	GameData.select_weapon("minigun")
	var cp1: Node2D = gc.get("_player")
	var cp2: Node2D = gc.get("_player2")
	cp1.global_position = Vector2(360, 355)
	if cp2 != null:
		cp2.global_position = Vector2(455, 290)
	gc.call("_spawn_mid_boss", "cyber_tank")
	gc.get("_camera").global_position = Vector2(520, 270)
	gc.get("_camera").reset_smoothing()
	for _i in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("06-coop-midboss.png"))

	# 6. July 2000 Original Mode
	_show_menu()
	_start_museum()
	var m := _active_scene
	m.set("_mode", 2)
	m.set("_new_guy", 25)
	for _i in range(8):
		m.call("_step_2000_frame")
	m.queue_redraw()
	for _i in range(4):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("05-og-2000-mode.png"))

	print("[SHOTS] Captured 6 screenshots to ", out_dir)
	get_tree().quit(0)


func _run_smoke_test() -> void:
	await get_tree().process_frame
	for stage_idx in range(GameData.STAGES.size()):
		_start_deluxe(stage_idx, false, false)
		for _i in range(4):
			await get_tree().process_frame
		print("[SMOKE] Stage %d OK: %s" % [stage_idx + 1, GameData.STAGES[stage_idx]["name"]])
	# Test Local 2-Player Co-Op + Mid-Boss + Lore Terminal
	_start_deluxe(2, false, true)
	await get_tree().process_frame
	_active_scene.call("_spawn_mid_boss", "cyber_tank")
	_active_scene.call("_on_lore_activated", "lore_future")
	for _i in range(4):
		await get_tree().process_frame
	print("[SMOKE] 2P Co-Op + Mid-Boss + Lore Terminal OK")
	GameData.activate_andrew_mode()
	await get_tree().process_frame
	print("[SMOKE] Andrew Mode OK (lasergun=%s)" % str(GameData.weapons["lasergun"]["have"]))
	_start_museum()
	for _i in range(4):
		await get_tree().process_frame
	print("[SMOKE] 2000 Camp Museum Mode OK")
	_show_menu()
	await get_tree().process_frame
	print("[SMOKE] ALL SYSTEMS GREEN!")
	get_tree().quit(0)


func _input(event: InputEvent) -> void:
	if not _menu_layer.visible or not _sub_panel.visible:
		return
	var back: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
	if back or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_sub_panel()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			_toggle_fullscreen()
			return
		if _active_scene != null and _active_scene.get_script() != _deluxe_script:
			return
		if event.unicode >= 97 and event.unicode <= 122:
			_typed_secret += char(event.unicode)
			if _typed_secret.length() > 12:
				_typed_secret = _typed_secret.right(12)
			if _typed_secret.ends_with("andrew"):
				_typed_secret = ""
				GameData.activate_andrew_mode()


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _build_menu_ui() -> void:
	_menu_layer = CanvasLayer.new()
	_menu_layer.layer = 5
	add_child(_menu_layer)

	_menu_root = Control.new()
	_menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_layer.add_child(_menu_root)

	# Deep alien space backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.045, 0.09, 1.0)
	_menu_root.add_child(bg)

	var poster := TextureRect.new()
	poster.name = "TitlePoster"
	poster.position = Vector2(32, 24)
	poster.size = Vector2(464, 464)
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	poster.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	poster.texture = preload("res://assets/arcade/cover.png")
	_menu_root.add_child(poster)

	_hint_lbl = Label.new()
	_hint_lbl.position = Vector2(36, 504)
	_hint_lbl.size = Vector2(888, 26)
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", Color(0.75, 0.8, 0.95))
	_menu_root.add_child(_hint_lbl)
	_update_hint_strip(GameData.using_gamepad)

	var panel := PanelContainer.new()
	panel.position = Vector2(522, 24)
	panel.size = Vector2(408, 470)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.1, 0.18, 0.94)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.19, 0.25, 0.41)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	_menu_root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "WHEN APES ATTACK"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.18))
	hdr.add_theme_color_override("font_outline_color", Color.BLACK)
	hdr.add_theme_constant_override("outline_size", 4)
	vb.add_child(hdr)

	var hs := Label.new()
	hs.name = "HighScoreLabel"
	hs.text = "HIGH SCORE: 0   |   BEST COMBO: 0"
	hs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hs.add_theme_font_size_override("font_size", 11)
	hs.add_theme_color_override("font_color", Color(1.0, 0.4, 0.85))
	vb.add_child(hs)

	_progress_lbl = Label.new()
	_progress_lbl.name = "CampaignProgressLabel"
	_progress_lbl.text = "CAMPAIGN: ACT 1 READY"
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_lbl.add_theme_font_size_override("font_size", 10)
	_progress_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0))
	vb.add_child(_progress_lbl)

	# --- Section 1: 2026+ MODERN REMAKE ---
	var remake_lbl := Label.new()
	remake_lbl.name = "RemakeSectionLabel"
	remake_lbl.text = "MODERN CAMPAIGN    /    SIX ACTS ON SIMIA-9"
	remake_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	remake_lbl.add_theme_font_size_override("font_size", 11)
	remake_lbl.add_theme_color_override("font_color", Color(0.25, 1.0, 0.45))
	vb.add_child(remake_lbl)

	var play_row := HBoxContainer.new()
	play_row.alignment = BoxContainer.ALIGNMENT_CENTER
	play_row.add_theme_constant_override("separation", 8)
	vb.add_child(play_row)

	_play_btn = _make_menu_btn("1P CAMPAIGN", Color(0.25, 1.0, 0.35), 14)
	_play_btn.name = "CampaignStartBtn"
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn.pressed.connect(func() -> void: _start_deluxe(0, false, false))
	play_row.add_child(_play_btn)

	_coop_btn = _make_menu_btn("2P COUCH CO-OP", Color(0.0, 0.96, 1.0), 13)
	_coop_btn.name = "CoopStartBtn"
	_coop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coop_btn.pressed.connect(_choose_coop_seat.bind(_start_deluxe.bind(0, false, true)))
	play_row.add_child(_coop_btn)

	_continue_btn = _make_menu_btn("CONTINUE CAMPAIGN: ACT 2", Color(1.0, 0.92, 0.2), 12)
	_continue_btn.name = "ContinueCampaignBtn"
	_continue_btn.visible = false
	_continue_btn.pressed.connect(_start_deluxe_checkpoint)
	vb.add_child(_continue_btn)

	_stages_btn = _make_menu_btn("STAGE SELECT", Color(0.0, 0.92, 1.0), 13)
	_stages_btn.name = "StageSelectBtn"
	_stages_btn.pressed.connect(_open_stage_select)
	vb.add_child(_stages_btn)

	_modes_btn = _make_menu_btn("ARCADE    /    SOLO, CO-OP & VERSUS", Color(1.0, 0.68, 0.1), 13)
	_modes_btn.name = "ModeSelectBtn"
	_modes_btn.pressed.connect(_open_arcade)
	vb.add_child(_modes_btn)

	# --- Section 2: JULY 2000 HISTORICAL ORIGINAL ARCHIVE (ISOLATED) ---
	var archive_box := PanelContainer.new()
	archive_box.name = "HistoricalArchivePanel"
	var asb := StyleBoxFlat.new()
	asb.bg_color = Color(0.11, 0.08, 0.18, 0.92)
	asb.border_width_left = 2
	asb.border_width_right = 2
	asb.border_width_top = 2
	asb.border_width_bottom = 2
	asb.border_color = Color(0.75, 0.55, 1.0)
	asb.corner_radius_top_left = 6
	asb.corner_radius_top_right = 6
	asb.corner_radius_bottom_left = 6
	asb.corner_radius_bottom_right = 6
	asb.content_margin_left = 8
	asb.content_margin_right = 8
	asb.content_margin_top = 6
	asb.content_margin_bottom = 6
	archive_box.add_theme_stylebox_override("panel", asb)
	vb.add_child(archive_box)

	var avb := VBoxContainer.new()
	avb.add_theme_constant_override("separation", 4)
	archive_box.add_child(avb)

	var archive_lbl := Label.new()
	archive_lbl.name = "ArchiveSectionLabel"
	archive_lbl.text = "DIGIPEN SUMMER CAMP    /    JULY 28, 2000"
	archive_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	archive_lbl.add_theme_font_size_override("font_size", 10)
	archive_lbl.add_theme_color_override("font_color", Color(0.88, 0.72, 1.0))
	avb.add_child(archive_lbl)

	var b_museum := _make_menu_btn("PLAY ORIGINAL", Color(0.75, 0.55, 1.0), 15)
	b_museum.name = "MuseumStartBtn"
	b_museum.pressed.connect(_start_museum)
	avb.add_child(b_museum)
	var update_poster := func() -> void:
		if b_museum.has_focus() or b_museum.is_hovered():
			poster.texture = preload("res://assets/bg/title.png")
		else:
			poster.texture = preload("res://assets/arcade/cover.png")
	b_museum.focus_entered.connect(update_poster)
	b_museum.focus_exited.connect(update_poster)
	b_museum.mouse_entered.connect(update_poster)
	b_museum.mouse_exited.connect(update_poster)

	var archive_help := Label.new()
	archive_help.name = "ArchiveHelperLabel"
	archive_help.text = "The camp game recreated in Godot. Separate from Campaign."
	archive_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	archive_help.autowrap_mode = TextServer.AUTOWRAP_WORD
	archive_help.add_theme_font_size_override("font_size", 10)
	archive_help.add_theme_color_override("font_color", Color(0.78, 0.74, 0.92))
	avb.add_child(archive_help)

	var b_row := HBoxContainer.new()
	b_row.alignment = BoxContainer.ALIGNMENT_CENTER
	b_row.add_theme_constant_override("separation", 8)
	vb.add_child(b_row)

	var b_set := _make_menu_btn("SETTINGS", Color(0.0, 0.85, 1.0), 12)
	b_set.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_set.pressed.connect(_open_settings)
	b_row.add_child(b_set)

	var b_info := _make_menu_btn("CONTROLS & 2000 CREDITS", Color(1.0, 0.88, 0.2), 12)
	b_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_info.pressed.connect(_open_credits_controls)
	b_row.add_child(b_info)

	# Quick settings row
	var toggles := HBoxContainer.new()
	toggles.alignment = BoxContainer.ALIGNMENT_CENTER
	toggles.add_theme_constant_override("separation", 8)
	vb.add_child(toggles)

	_crt_btn = _make_menu_btn("CRT: ON" if GameData.crt_enabled else "CRT: OFF", Color(0.45, 0.55, 0.8), 11)
	_crt_btn.name = "CrtToggleBtn"
	_crt_btn.pressed.connect(func() -> void:
		GameData.crt_enabled = not GameData.crt_enabled
		GameData.save_settings()
		_crt_mat.set_shader_parameter("enabled", GameData.crt_enabled)
		_crt_btn.text = "CRT: ON" if GameData.crt_enabled else "CRT: OFF"
	)
	toggles.add_child(_crt_btn)

	_ost_btn = _make_menu_btn("OST: ON" if AudioEngine.music_enabled else "OST: OFF", Color(0.45, 0.55, 0.8), 11)
	_ost_btn.name = "OstToggleBtn"
	_ost_btn.pressed.connect(func() -> void:
		var on := AudioEngine.toggle_music()
		_ost_btn.text = "OST: ON" if on else "OST: OFF"
	)
	toggles.add_child(_ost_btn)

	_sfx_btn = _make_menu_btn("SFX: ON" if AudioEngine.sfx_enabled else "SFX: OFF", Color(0.45, 0.55, 0.8), 11)
	_sfx_btn.name = "SfxToggleBtn"
	_sfx_btn.pressed.connect(func() -> void:
		var on := AudioEngine.toggle_sfx()
		_sfx_btn.text = "SFX: ON" if on else "SFX: OFF"
	)
	toggles.add_child(_sfx_btn)

	# Explicit deterministic focus neighbors for keyboard & gamepad navigation
	_play_btn.focus_neighbor_right = _play_btn.get_path_to(_coop_btn)
	_play_btn.focus_neighbor_bottom = _play_btn.get_path_to(_stages_btn)
	_coop_btn.focus_neighbor_left = _coop_btn.get_path_to(_play_btn)
	_coop_btn.focus_neighbor_bottom = _coop_btn.get_path_to(_stages_btn)
	_continue_btn.focus_neighbor_top = _continue_btn.get_path_to(_play_btn)
	_continue_btn.focus_neighbor_bottom = _continue_btn.get_path_to(_stages_btn)
	_stages_btn.focus_neighbor_top = _stages_btn.get_path_to(_play_btn)
	_stages_btn.focus_neighbor_bottom = _stages_btn.get_path_to(_modes_btn)
	_modes_btn.focus_neighbor_top = _modes_btn.get_path_to(_stages_btn)
	_modes_btn.focus_neighbor_bottom = _modes_btn.get_path_to(b_museum)
	b_museum.focus_neighbor_top = b_museum.get_path_to(_modes_btn)
	b_museum.focus_neighbor_bottom = b_museum.get_path_to(b_set)
	b_set.focus_neighbor_top = b_set.get_path_to(b_museum)
	b_set.focus_neighbor_right = b_set.get_path_to(b_info)
	b_info.focus_neighbor_top = b_info.get_path_to(b_museum)
	b_info.focus_neighbor_left = b_info.get_path_to(b_set)

	# Sub-overlay container for Stage Select & Credits/Controls
	_sub_panel = ColorRect.new()
	_sub_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sub_panel.color = Color(0.035, 0.045, 0.10)
	_sub_panel.visible = false
	_menu_root.add_child(_sub_panel)


func _build_global_fx_layer() -> void:
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 100
	add_child(fx_layer)

	# Secret "ANDREW DID NOTHING" fullscreen flash overlay
	_andrew_overlay = TextureRect.new()
	_andrew_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_andrew_overlay.texture = load("res://assets/bg/andrew_did_nothing.png")
	_andrew_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_andrew_overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_andrew_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_andrew_overlay.visible = false
	fx_layer.add_child(_andrew_overlay)

	_andrew_badge = Label.new()
	_andrew_badge.text = "★ ANDREW MODE ACTIVE ★"
	_andrew_badge.position = Vector2(14, 38)
	_andrew_badge.add_theme_font_size_override("font_size", 13)
	_andrew_badge.add_theme_color_override("font_color", Color(1.0, 0.25, 0.85))
	_andrew_badge.add_theme_color_override("font_outline_color", Color.BLACK)
	_andrew_badge.add_theme_constant_override("outline_size", 3)
	_andrew_badge.visible = false
	fx_layer.add_child(_andrew_badge)

	# Optional CRT scanline shader overlay
	_crt_rect = ColorRect.new()
	_crt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crt_mat = ShaderMaterial.new()
	_crt_mat.shader = load("res://assets/shaders/crt.gdshader")
	_crt_mat.set_shader_parameter("enabled", GameData.crt_enabled)
	_crt_rect.material = _crt_mat
	fx_layer.add_child(_crt_rect)


func _show_menu() -> void:
	# A lone controller always returns to P1 for solo play and the camp menu.
	if SeatInput.get_seat_device(0) < 0 and SeatInput.get_seat_device(1) >= 0:
		SeatInput.assign_seat_device(0, SeatInput.get_seat_device(1), true)
	_andrew_badge.visible = GameData.andrew_mode
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	Engine.time_scale = 1.0
	get_tree().paused = false
	_menu_layer.visible = true
	_sub_panel.visible = false
	AudioEngine.play_music("menu")
	var hs := _menu_root.find_child("HighScoreLabel", true, false) as Label
	if hs != null:
		hs.text = "HIGH SCORE: %d   |   BEST COMBO: %d" % [GameData.high_score, GameData.best_combo]
	_refresh_campaign_progress_ui()
	if _crt_btn != null:
		_crt_btn.text = "CRT: ON" if GameData.crt_enabled else "CRT: OFF"
	if _ost_btn != null:
		_ost_btn.text = "OST: ON" if AudioEngine.music_enabled else "OST: OFF"
	if _sfx_btn != null:
		_sfx_btn.text = "SFX: ON" if AudioEngine.sfx_enabled else "SFX: OFF"
	if _play_btn != null:
		var primary := _continue_btn if _continue_btn.visible else _play_btn
		primary.call_deferred("grab_focus")


func _refresh_campaign_progress_ui() -> void:
	if _progress_lbl != null:
		var unlocked_idx := clampi(GameData.highest_unlocked_stage, 0, GameData.STAGES.size() - 1)
		var unlocked_code := str(GameData.STAGES[unlocked_idx]["code"])
		var cleared_count := GameData.cleared_stages.size()
		if unlocked_idx > 0 or cleared_count > 0:
			var act1_tag := " | ACT 1 CLEARED" if GameData.is_stage_cleared_persisted(0) else ""
			_progress_lbl.text = "CAMPAIGN: %s UNLOCKED%s (%d/%d ACTS)" % [unlocked_code, act1_tag, cleared_count, GameData.STAGES.size()]
		else:
			_progress_lbl.text = "CAMPAIGN: ACT 1 READY (NEW RUN)"
	if _continue_btn != null and _play_btn != null and _coop_btn != null and _stages_btn != null:
		var can_resume := GameData.has_resumable_checkpoint()
		_continue_btn.visible = can_resume
		if can_resume:
			var cp := GameData.campaign_checkpoint
			_continue_btn.text = "CONTINUE %s: %s (SCORE %d)" % [
				str(cp.get("stage_code", "ACT 2")),
				str(cp.get("stage_name", "")),
				int(cp.get("score", 0)),
			]
			_play_btn.focus_neighbor_bottom = _play_btn.get_path_to(_continue_btn)
			_coop_btn.focus_neighbor_bottom = _coop_btn.get_path_to(_continue_btn)
			_continue_btn.focus_neighbor_top = _continue_btn.get_path_to(_play_btn)
			_continue_btn.focus_neighbor_bottom = _continue_btn.get_path_to(_stages_btn)
			_stages_btn.focus_neighbor_top = _stages_btn.get_path_to(_continue_btn)
		else:
			_play_btn.focus_neighbor_bottom = _play_btn.get_path_to(_stages_btn)
			_coop_btn.focus_neighbor_bottom = _coop_btn.get_path_to(_stages_btn)
			_stages_btn.focus_neighbor_top = _stages_btn.get_path_to(_play_btn)


func _update_hint_strip(is_gamepad: bool) -> void:
	if _hint_lbl == null:
		return
	if is_gamepad:
		_hint_lbl.text = "GAMEPAD: L-STICK Move · A Jump/Jetpack · LB/LT Wheelie Dash · R-STICK/RT Shoot · RB/Y Weapons · START Pause"
	else:
		_hint_lbl.text = "KB+M: WASD Move · SPACE Jump/Jetpack · SHIFT Wheelie Dash · MOUSE/ARROWS Shoot · 1-4 Weapons · F11 Fullscreen"


func _start_deluxe(start_stage: int, is_endless: bool, is_coop: bool = false) -> void:
	if _active_scene != null and is_instance_valid(_active_scene):
		_active_scene.queue_free()
		_active_scene = null
	_menu_layer.visible = false
	GameData.reset_run(start_stage, is_endless, is_coop)
	var game := Node2D.new()
	game.set_script(_deluxe_script)
	game.return_to_menu.connect(_show_menu)
	add_child(game)
	_active_scene = game


func _start_deluxe_checkpoint() -> void:
	if _active_scene != null and is_instance_valid(_active_scene):
		_active_scene.queue_free()
		_active_scene = null
	_menu_layer.visible = false
	GameData.resume_campaign_checkpoint()
	var game := Node2D.new()
	game.set_script(_deluxe_script)
	game.return_to_menu.connect(_show_menu)
	add_child(game)
	_active_scene = game


func _start_isolated_mode(scene: Node2D) -> void:
	_typed_secret = ""
	_andrew_badge.hide()
	_andrew_overlay.hide()
	if _active_scene != null and is_instance_valid(_active_scene):
		_active_scene.queue_free()
	_menu_layer.visible = false
	_sub_panel.visible = false
	SeatInput.clear_all_states()
	_active_scene = scene
	add_child(scene)


func _start_museum() -> void:
	var museum := Node2D.new()
	museum.set_script(_museum_script)
	museum.exit_museum.connect(_show_menu)
	_start_isolated_mode(museum)


func _start_special_delivery(is_coop: bool) -> void:
	var delivery := Node2D.new()
	delivery.set_script(load("res://scripts/modes/special_delivery.gd"))
	delivery.set("coop_mode", is_coop)
	delivery.return_to_menu.connect(_show_menu)
	_start_isolated_mode(delivery)


func _start_tree_cup(versus: bool) -> void:
	var cup := Node2D.new()
	cup.set_script(load("res://scripts/modes/tree_cup.gd"))
	cup.set("coop_mode", versus)
	cup.return_to_menu.connect(_show_menu)
	_start_isolated_mode(cup)


func _start_reentry() -> void:
	var race := Node2D.new()
	race.set_script(load("res://scripts/modes/reentry.gd"))
	race.return_to_menu.connect(_show_menu)
	_start_isolated_mode(race)


func _close_sub_panel() -> void:
	if _sub_panel.has_node("ArcadeSeats"):
		_open_arcade()
		return
	var arcade := _sub_panel.has_node("Arcade")
	_sub_panel.hide()
	var target := _modes_btn if arcade else _play_btn
	if _sub_panel.has_node("CampaignSeats"):
		target = _coop_btn
	target.call_deferred("grab_focus")


func _choose_coop_seat(start: Callable) -> void:
	var p1 := SeatInput.get_seat_device(0)
	var p2 := SeatInput.get_seat_device(1)
	if (p1 < 0) == (p2 < 0):
		start.call()
		return
	var from_arcade := _sub_panel.visible
	_clear_sub_panel()
	_sub_panel.show()
	var center := CenterContainer.new()
	center.name = "ArcadeSeats" if from_arcade else "CampaignSeats"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sub_panel.add_child(center)
	var buttons := VBoxContainer.new()
	buttons.custom_minimum_size.x = 438
	buttons.add_theme_constant_override("separation", 14)
	center.add_child(buttons)
	var gold := Color(1.0, 0.84, 0.17)
	_arcade_label(buttons, "Who has the controller?", 26, gold)
	_arcade_label(buttons, "Both players can also use the shared keyboard.", 15, Color.WHITE)
	var choices: Array[Button] = []
	for seat in 2:
		var keys := "P2 on J / L, I, O, U" if seat == 0 else "P1 on A / D, Space, Shift, mouse"
		var btn := _make_menu_btn("P%d on controller   ·   %s" % [seat + 1, keys], gold)
		btn.name = "PadSeat%d" % seat
		buttons.add_child(btn)
		btn.pressed.connect(_launch_coop.bind(start, seat))
		choices.append(btn)
	var back := _make_menu_btn("BACK", Color(0.68, 0.69, 0.82), 12)
	back.pressed.connect(_close_sub_panel)
	buttons.add_child(back)
	choices.append(back)
	_focus_column(choices)


func _launch_coop(start: Callable, seat: int) -> void:
	# Re-read devices in case a pad was connected or unplugged at this prompt.
	var p1 := SeatInput.get_seat_device(0)
	var p2 := SeatInput.get_seat_device(1)
	if (p1 < 0) != (p2 < 0):
		SeatInput.assign_seat_device(seat, maxi(p1, p2), true)
	start.call()


func _arcade_label(parent: Control, copy: String, size_px: int, color: Color) -> void:
	var label := Label.new()
	label.text = copy
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)


func _open_arcade() -> void:
	_clear_sub_panel()
	_sub_panel.show()
	var row := HBoxContainer.new()
	row.name = "Arcade"
	row.position = Vector2(44, 24)
	row.size = Vector2(872, 492)
	row.add_theme_constant_override("separation", 36)
	_sub_panel.add_child(row)

	var poster := TextureRect.new()
	poster.texture = load("res://assets/arcade/special_delivery.png")
	poster.custom_minimum_size = Vector2(428, 428)
	poster.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	poster.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	row.add_child(poster)

	var seal := TextureRect.new()
	seal.texture = load("res://assets/arcade/crown_banana.png")
	seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	seal.size = Vector2(74, 74)
	seal.position = Vector2(361, 370)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poster.add_child(seal)

	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.alignment = BoxContainer.ALIGNMENT_CENTER
	options.add_theme_constant_override("separation", 4)
	row.add_child(options)
	var gold := Color(1.0, 0.84, 0.17)
	var ice := Color(0.2, 0.94, 1.0)
	_arcade_label(options, "ARCADE", 14, ice)
	_arcade_label(options, "Special Delivery", 21, gold)
	_arcade_label(options, "Deliver three boxes. Shoot fruit to power the belt.", 14, Color.WHITE)
	var solo := _make_menu_btn("1P  ·  SPECIAL DELIVERY", gold)
	solo.name = "DeliverySoloBtn"
	solo.pressed.connect(_start_special_delivery.bind(false))
	options.add_child(solo)
	var team := _make_menu_btn("2P  ·  SPECIAL DELIVERY", gold)
	team.name = "DeliveryCoopBtn"
	team.pressed.connect(_choose_coop_seat.bind(_start_special_delivery.bind(true)))
	options.add_child(team)
	options.add_child(HSeparator.new())
	var lime := Color(0.57, 1.0, 0.4)
	_arcade_label(options, "The Last Tree Cup", 21, lime)
	_arcade_label(options, "Lob a seed. Win a point. Grow a springboard.", 14, Color.WHITE)
	var practice := _make_menu_btn("1P  ·  TARGET CHALLENGE", lime)
	practice.name = "TreeCupSoloBtn"
	practice.pressed.connect(_start_tree_cup.bind(false))
	options.add_child(practice)
	var versus := _make_menu_btn("2P  ·  VERSUS", lime)
	versus.name = "TreeCupVersusBtn"
	versus.pressed.connect(_choose_coop_seat.bind(_start_tree_cup.bind(true)))
	options.add_child(versus)
	options.add_child(HSeparator.new())
	_arcade_label(options, "Endless Horde", 21, ice)
	_arcade_label(options, "Hold the factory floor for as long as you can.", 14, Color.WHITE)
	var horde := _make_menu_btn("1P  ·  ENDLESS HORDE", ice)
	horde.name = "EndlessBtn"
	horde.pressed.connect(_start_deluxe.bind(3, true, false))
	options.add_child(horde)
	var duo := _make_menu_btn("2P  ·  ENDLESS HORDE", ice)
	duo.name = "EndlessCoopBtn"
	duo.pressed.connect(_choose_coop_seat.bind(_start_deluxe.bind(3, true, true)))
	options.add_child(duo)
	options.add_child(HSeparator.new())
	var race := _make_menu_btn("1P  ·  RE-ENTRY    /    DOWNHILL TIME TRIAL", Color("#ff805e"), 13)
	race.name = "ReentryBtn"
	race.pressed.connect(_start_reentry)
	options.add_child(race)
	var back := _make_menu_btn("BACK", Color(0.68, 0.69, 0.82), 12)
	back.pressed.connect(_close_sub_panel)
	options.add_child(back)
	_focus_column([solo, team, practice, versus, horde, duo, race, back])


func _focus_column(buttons: Array[Button]) -> void:
	for i in buttons.size():
		var button: Button = buttons[i]
		button.focus_neighbor_top = button.get_path_to(buttons[i - 1])
		button.focus_neighbor_bottom = button.get_path_to(buttons[(i + 1) % buttons.size()])
		button.focus_neighbor_left = button.get_path_to(button)
		button.focus_neighbor_right = button.get_path_to(button)
	buttons[0].call_deferred("grab_focus")


func _open_stage_select() -> void:
	_clear_sub_panel()
	_sub_panel.visible = true
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sub_panel.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	center.add_child(vb)

	var title := Label.new()
	title.text = "SELECT ACT — PLANET SIMIA-9"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.0, 0.95, 1.0))
	vb.add_child(title)

	var first_btn: Button = null
	var cp_stage := int(GameData.campaign_checkpoint.get("stage_index", -1)) if GameData.has_resumable_checkpoint() else -1
	for st in GameData.STAGES:
		var s_idx: int = st["index"]
		var badge := ""
		if GameData.is_stage_cleared_persisted(s_idx):
			badge = " [CLEARED]"
		elif s_idx == cp_stage:
			badge = " [UNLOCKED | CHECKPOINT]"
		elif s_idx > 0 and GameData.is_stage_unlocked_persisted(s_idx):
			badge = " [UNLOCKED]"
		var btn := _make_menu_btn("%s: %s%s" % [st["code"], st["name"], badge], st["accent"], 14)
		btn.name = "StageSelectActBtn_%d" % s_idx
		btn.custom_minimum_size = Vector2(540, 42)
		btn.pressed.connect(func() -> void: _start_deluxe(s_idx, false))
		vb.add_child(btn)
		if first_btn == null:
			first_btn = btn

	var back := _make_menu_btn("← BACK", Color(1.0, 0.35, 0.5))
	back.name = "StageSelectBackBtn"
	back.pressed.connect(func() -> void:
		_sub_panel.visible = false
		if _play_btn != null:
			_play_btn.call_deferred("grab_focus")
	)
	vb.add_child(back)
	if first_btn != null:
		first_btn.call_deferred("grab_focus")


func _open_settings() -> void:
	_clear_sub_panel()
	_sub_panel.visible = true
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sub_panel.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	center.add_child(vb)

	var title := Label.new()
	title.text = "2026+ SETTINGS, CONTROLLER & AUDIO PACK"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.0, 0.95, 1.0))
	vb.add_child(title)

	var pack_status := " (ElevenLabs Loaded!)" if AudioEngine.has_deluxe_pack() else " (Synth+Hybrid · Run ElevenLabs script to upgrade)"
	var b_pack := _make_menu_btn("AUDIO PACK: " + ("2026+ DELUXE" + pack_status if GameData.audio_pack == "deluxe" else "2000 CLASSIC MIC WAVs"), Color(1.0, 0.85, 0.15), 13)
	b_pack.custom_minimum_size = Vector2(540, 38)
	b_pack.pressed.connect(func() -> void:
		GameData.audio_pack = "classic_2000" if GameData.audio_pack == "deluxe" else "deluxe"
		GameData.save_settings()
		_open_settings()
	)
	vb.add_child(b_pack)

	var b_shake := _make_menu_btn("SCREEN SHAKE: %d%%" % int(GameData.shake_intensity * 100.0), Color(0.25, 1.0, 0.35), 13)
	b_shake.custom_minimum_size = Vector2(540, 36)
	b_shake.pressed.connect(func() -> void:
		GameData.shake_intensity = 0.0 if GameData.shake_intensity >= 0.9 else (0.5 if GameData.shake_intensity < 0.25 else 1.0)
		GameData.save_settings()
		_open_settings()
	)
	vb.add_child(b_shake)

	var b_hit := _make_menu_btn("IMPACT HITSTOP FREEZE: %s" % ("ON" if GameData.hitstop_enabled else "OFF"), Color(0.25, 1.0, 0.35), 13)
	b_hit.custom_minimum_size = Vector2(540, 36)
	b_hit.pressed.connect(func() -> void:
		GameData.hitstop_enabled = not GameData.hitstop_enabled
		GameData.save_settings()
		_open_settings()
	)
	vb.add_child(b_hit)

	var b_rumble := _make_menu_btn("CONTROLLER HAPTIC RUMBLE: %s" % ("ON" if GameData.rumble_enabled else "OFF"), Color(0.0, 0.92, 1.0), 13)
	b_rumble.custom_minimum_size = Vector2(540, 36)
	b_rumble.pressed.connect(func() -> void:
		GameData.rumble_enabled = not GameData.rumble_enabled
		GameData.save_settings()
		if GameData.rumble_enabled:
			Juice.rumble(0.4, 0.5, 0.15)
		_open_settings()
	)
	vb.add_child(b_rumble)

	var b_aim := _make_menu_btn("GAMEPAD / ARROW AIM ASSIST: %s" % ("ON" if GameData.aim_assist else "OFF"), Color(0.0, 0.92, 1.0), 13)
	b_aim.custom_minimum_size = Vector2(540, 36)
	b_aim.pressed.connect(func() -> void:
		GameData.aim_assist = not GameData.aim_assist
		GameData.save_settings()
		_open_settings()
	)
	vb.add_child(b_aim)

	var b_crt := _make_menu_btn("CRT ARCADE SCANLINES: %s" % ("ON" if GameData.crt_enabled else "OFF"), Color(1.0, 0.4, 0.85), 13)
	b_crt.custom_minimum_size = Vector2(540, 36)
	b_crt.pressed.connect(func() -> void:
		GameData.crt_enabled = not GameData.crt_enabled
		GameData.save_settings()
		_open_settings()
	)
	vb.add_child(b_crt)

	var b_fs := _make_menu_btn("TOGGLE FULLSCREEN (F11 / ALT+ENTER)", Color(0.75, 0.55, 1.0), 13)
	b_fs.custom_minimum_size = Vector2(540, 36)
	b_fs.pressed.connect(_toggle_fullscreen)
	vb.add_child(b_fs)

	var back := _make_menu_btn("← SAVE & BACK", Color(1.0, 0.35, 0.5), 14)
	back.pressed.connect(func() -> void:
		_sub_panel.visible = false
		if _play_btn != null:
			_play_btn.call_deferred("grab_focus")
	)
	vb.add_child(back)
	b_pack.call_deferred("grab_focus")


func _open_credits_controls() -> void:
	_clear_sub_panel()
	_sub_panel.visible = true
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sub_panel.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	center.add_child(vb)

	var hdr := Label.new()
	hdr.text = "ORIGINAL JULY 2000 DIGIPEN CAMP ARCHIVE"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
	vb.add_child(hdr)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	vb.add_child(row)

	for path in ["res://assets/bg/controls.png", "res://assets/bg/credits.png"]:
		var img := TextureRect.new()
		img.texture = load(path)
		img.custom_minimum_size = Vector2(410, 310)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(img)

	var tip := Label.new()
	tip.text = "2026+ TIP: Hold SPACE to Jetpack · SHIFT to Wheelie Ram · Shoot Flying Bananas to Parry! · Psst... try typing 'andrew'"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", Color(0.25, 1.0, 0.35))
	vb.add_child(tip)

	var back := _make_menu_btn("← BACK", Color(0.0, 0.92, 1.0))
	back.pressed.connect(func() -> void:
		_sub_panel.visible = false
		if _play_btn != null:
			_play_btn.call_deferred("grab_focus")
	)
	vb.add_child(back)
	back.call_deferred("grab_focus")


func _on_andrew_mode() -> void:
	AudioEngine.play_synth("unlock", 0.9, 1.05, 0.0)
	Juice.add_shake(0.6)
	_andrew_badge.visible = true
	_andrew_overlay.visible = true
	_andrew_overlay.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(_andrew_overlay, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void: _andrew_overlay.visible = false)


func _clear_sub_panel() -> void:
	for c in _sub_panel.get_children():
		_sub_panel.remove_child(c)
		c.queue_free()


func _make_menu_btn(txt: String, accent: Color, font_size: int = 14) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.13, 0.24)
	sb.border_width_left = 4
	sb.border_color = accent
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", sb)
	var hb := sb.duplicate() as StyleBoxFlat
	hb.bg_color = Color(accent.r * 0.35, accent.g * 0.35, accent.b * 0.35, 0.95)
	b.add_theme_stylebox_override("hover", hb)
	var fb := hb.duplicate() as StyleBoxFlat
	fb.set_border_width_all(2)
	fb.border_color = Color.WHITE
	b.add_theme_stylebox_override("focus", fb)
	return b
