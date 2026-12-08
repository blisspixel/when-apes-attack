extends Node

## Root controller for WHEN APES ATTACK (2026+ Edition):
##   - Animated MS-Paint-Punk Title & Main Menu
##   - Stage Select (All 5 Acts of Planet Simia-9)
##   - 2026+ Deluxe Campaign & Endless Bananalator Horde
##   - Bonus 2000 Camp Museum Mode (original July 28, 2000 game)
##   - Controls & Original July 2000 Credits Viewer
##   - Global CRT Scanline Post-FX + Secret "ANDREW DID NOTHING" Easter Egg!

var _active_scene: Node = null
var _menu_layer: CanvasLayer
var _menu_root: Control
var _sub_panel: Control
var _crt_rect: ColorRect
var _crt_mat: ShaderMaterial
var _andrew_overlay: TextureRect
var _andrew_badge: Label
var _typed_secret: String = ""

var _deluxe_script := preload("res://scripts/modes/deluxe_game.gd")
var _museum_script := preload("res://scripts/modes/classic_museum.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_menu_ui()
	_build_global_fx_layer()
	GameData.andrew_mode_triggered.connect(_on_andrew_mode)
	_show_menu()
	if "--smoke-test" in OS.get_cmdline_user_args():
		call_deferred("_run_smoke_test")


func _run_smoke_test() -> void:
	await get_tree().process_frame
	for stage_idx in range(GameData.STAGES.size()):
		_start_deluxe(stage_idx, false)
		for _i in range(4):
			await get_tree().process_frame
		print("[SMOKE] Stage %d OK: %s" % [stage_idx + 1, GameData.STAGES[stage_idx]["name"]])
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


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.unicode >= 97 and event.unicode <= 122:
			_typed_secret += char(event.unicode)
			if _typed_secret.length() > 12:
				_typed_secret = _typed_secret.right(12)
			if _typed_secret.ends_with("andrew"):
				_typed_secret = ""
				GameData.activate_andrew_mode()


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

	# Subtle original title poster art on the left side
	var poster := TextureRect.new()
	poster.texture = load("res://assets/bg/title.png")
	poster.position = Vector2(36, 74)
	poster.size = Vector2(465, 348)
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_menu_root.add_child(poster)

	# Frodo & Boss preview badge under poster
	var lore_lbl := Label.new()
	lore_lbl.text = "CRASH-LANDED ON PLANET SIMIA-9 · JULY 2000 → 2026+ EDITION"
	lore_lbl.position = Vector2(36, 434)
	lore_lbl.size = Vector2(470, 30)
	lore_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lore_lbl.add_theme_font_size_override("font_size", 13)
	lore_lbl.add_theme_color_override("font_color", Color(0.0, 0.95, 1.0))
	_menu_root.add_child(lore_lbl)

	var hint_lbl := Label.new()
	hint_lbl.text = "WASD Move · SPACE Jump/Jetpack · SHIFT Wheelie Dash · MOUSE/ARROWS Shoot · 1-4 Weapons"
	hint_lbl.position = Vector2(36, 496)
	hint_lbl.size = Vector2(888, 28)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 13)
	hint_lbl.add_theme_color_override("font_color", Color(0.75, 0.8, 0.95))
	_menu_root.add_child(hint_lbl)

	# Right-side Arcade Menu Panel
	var panel := PanelContainer.new()
	panel.position = Vector2(530, 62)
	panel.size = Vector2(394, 412)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.1, 0.18, 0.94)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.25, 1.0, 0.35)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	_menu_root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "PROJECT FRODO · 2026+"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.18))
	hdr.add_theme_color_override("font_outline_color", Color.BLACK)
	hdr.add_theme_constant_override("outline_size", 4)
	vb.add_child(hdr)

	var hs := Label.new()
	hs.name = "HighScoreLabel"
	hs.text = "HIGH SCORE: 0   |   BEST COMBO: 0"
	hs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hs.add_theme_font_size_override("font_size", 12)
	hs.add_theme_color_override("font_color", Color(1.0, 0.4, 0.85))
	vb.add_child(hs)

	var b_play := _make_menu_btn("PLAY 2026+ CAMPAIGN (5 ACTS)", Color(0.25, 1.0, 0.35))
	b_play.pressed.connect(func() -> void: _start_deluxe(0, false))
	vb.add_child(b_play)

	var b_stages := _make_menu_btn("STAGE SELECT (JUNGLE → SPACE BOSS)", Color(0.0, 0.92, 1.0))
	b_stages.pressed.connect(_open_stage_select)
	vb.add_child(b_stages)

	var b_endless := _make_menu_btn("ENDLESS BANANALATOR HORDE", Color(1.0, 0.6, 0.1))
	b_endless.pressed.connect(func() -> void: _start_deluxe(3, true))
	vb.add_child(b_endless)

	var b_museum := _make_menu_btn("2000 CAMP MUSEUM (OG FRODO.EXE)", Color(0.75, 0.55, 1.0))
	b_museum.pressed.connect(_start_museum)
	vb.add_child(b_museum)

	var b_info := _make_menu_btn("CONTROLS & JULY 2000 CREDITS", Color(1.0, 0.88, 0.2))
	b_info.pressed.connect(_open_credits_controls)
	vb.add_child(b_info)

	# Quick settings row
	var toggles := HBoxContainer.new()
	toggles.alignment = BoxContainer.ALIGNMENT_CENTER
	toggles.add_theme_constant_override("separation", 8)
	vb.add_child(toggles)

	var b_crt := _make_menu_btn("CRT: ON", Color(0.45, 0.55, 0.8), 11)
	b_crt.pressed.connect(func() -> void:
		GameData.crt_enabled = not GameData.crt_enabled
		_crt_mat.set_shader_parameter("enabled", GameData.crt_enabled)
		b_crt.text = "CRT: ON" if GameData.crt_enabled else "CRT: OFF"
	)
	toggles.add_child(b_crt)

	var b_ost := _make_menu_btn("OST: ON", Color(0.45, 0.55, 0.8), 11)
	b_ost.pressed.connect(func() -> void:
		var on := AudioEngine.toggle_music()
		b_ost.text = "OST: ON" if on else "OST: OFF"
	)
	toggles.add_child(b_ost)

	var b_sfx := _make_menu_btn("SFX: ON", Color(0.45, 0.55, 0.8), 11)
	b_sfx.pressed.connect(func() -> void:
		var on := AudioEngine.toggle_sfx()
		b_sfx.text = "SFX: ON" if on else "SFX: OFF"
	)
	toggles.add_child(b_sfx)

	# Sub-overlay container for Stage Select & Credits/Controls
	_sub_panel = ColorRect.new()
	_sub_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sub_panel.color = Color(0.02, 0.03, 0.07, 0.94)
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
	_andrew_badge.position = Vector2(14, 10)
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
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	get_tree().paused = false
	_menu_layer.visible = true
	_sub_panel.visible = false
	AudioEngine.play_music("menu")
	var hs := _menu_root.find_child("HighScoreLabel", true, false) as Label
	if hs != null:
		hs.text = "HIGH SCORE: %d   |   BEST COMBO: %d" % [GameData.high_score, GameData.best_combo]


func _start_deluxe(start_stage: int, is_endless: bool) -> void:
	_menu_layer.visible = false
	GameData.reset_run(start_stage, is_endless)
	var game := Node2D.new()
	game.set_script(_deluxe_script)
	game.return_to_menu.connect(_show_menu)
	add_child(game)
	_active_scene = game


func _start_museum() -> void:
	_menu_layer.visible = false
	var museum := Node2D.new()
	museum.set_script(_museum_script)
	museum.exit_museum.connect(_show_menu)
	add_child(museum)
	_active_scene = museum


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

	for st in GameData.STAGES:
		var s_idx: int = st["index"]
		var btn := _make_menu_btn("%s: %s" % [st["code"], st["name"]], st["accent"], 15)
		btn.custom_minimum_size = Vector2(460, 44)
		btn.pressed.connect(func() -> void: _start_deluxe(s_idx, false))
		vb.add_child(btn)

	var back := _make_menu_btn("← BACK", Color(1.0, 0.35, 0.5))
	back.pressed.connect(func() -> void: _sub_panel.visible = false)
	vb.add_child(back)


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
	back.pressed.connect(func() -> void: _sub_panel.visible = false)
	vb.add_child(back)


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
		c.queue_free()


func _make_menu_btn(txt: String, accent: Color, font_size: int = 14) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.13, 0.24)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = accent
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", sb)
	var hb := sb.duplicate() as StyleBoxFlat
	hb.bg_color = Color(accent.r * 0.35, accent.g * 0.35, accent.b * 0.35, 0.95)
	b.add_theme_stylebox_override("hover", hb)
	return b
