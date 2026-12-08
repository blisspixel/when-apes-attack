extends CanvasLayer

## Deluxe 2026+ Arcade HUD, Boss HP Bar, Stage Intro Card,
## Bananalator Scrap Shop (Between-Stage Upgrades), Pause, Game Over, and Victory overlays.

signal shop_continue_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed

var _hp_bar: ProgressBar
var _hp_lbl: Label
var _jet_bar: ProgressBar
var _lives_lbl: Label
var _score_lbl: Label
var _banana_lbl: Label
var _obj_lbl: Label
var _combo_lbl: Label
var _weapon_boxes: Dictionary = {}

# Boss bar
var _boss_panel: PanelContainer
var _boss_bar: ProgressBar
var _boss_lbl: Label

# Overlays
var _intro_panel: Control
var _intro_title: Label
var _intro_lore: Label
var _intro_img: TextureRect
var _go_arrow: Label

var _shop_panel: Control
var _shop_cards: HBoxContainer
var _shop_banana_lbl: Label

var _pause_panel: Control
var _gameover_panel: Control
var _gameover_stats: Label
var _victory_panel: Control
var _victory_stats: Label
var _lore_toast: PanelContainer
var _lore_toast_title: Label
var _lore_toast_body: Label


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()
	_build_boss_bar()
	_build_intro_banner()
	_build_shop_overlay()
	_build_pause_overlay()
	_build_gameover_overlay()
	_build_victory_overlay()
	_build_lore_toast()

	GameData.stats_changed.connect(refresh_hud)
	GameData.weapon_changed.connect(func(_w: String) -> void: refresh_hud())
	GameData.combo_changed.connect(_on_combo_changed)
	refresh_hud()


func _build_hud() -> void:
	# Bottom 60px arcade bar (homage to original 2000 init.cpp black bottom bar!)
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -62
	bar.offset_bottom = 0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.11, 0.94)
	sb.border_width_top = 2
	sb.border_color = Color(0.0, 0.9, 1.0, 0.7)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	bar.add_theme_stylebox_override("panel", sb)
	add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	bar.add_child(hbox)

	# Left: HP + Jetpack + Lives
	var vitals := VBoxContainer.new()
	vitals.custom_minimum_size = Vector2(185, 0)
	vitals.add_theme_constant_override("separation", 3)
	hbox.add_child(vitals)

	var hp_row := HBoxContainer.new()
	vitals.add_child(hp_row)
	_hp_lbl = _make_label("HP 100/100", 12, Color(1.0, 0.32, 0.32))
	hp_row.add_child(_hp_lbl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(sp)
	_lives_lbl = _make_label("LIVES x3", 12, Color(0.35, 0.75, 1.0))
	hp_row.add_child(_lives_lbl)

	_hp_bar = _make_bar(Color(0.95, 0.2, 0.25), 11)
	vitals.add_child(_hp_bar)

	var jet_row := HBoxContainer.new()
	jet_row.add_theme_constant_override("separation", 6)
	vitals.add_child(jet_row)
	jet_row.add_child(_make_label("JET", 10, Color(0.0, 0.95, 1.0)))
	_jet_bar = _make_bar(Color(0.0, 0.9, 1.0), 8)
	_jet_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jet_row.add_child(_jet_bar)

	# Center: 4 Weapon Slots (Nick Seal's weapons.cpp!)
	var w_hbox := HBoxContainer.new()
	w_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	w_hbox.add_theme_constant_override("separation", 6)
	hbox.add_child(w_hbox)

	for wid in GameData.WEAPON_ORDER:
		var wdef: Dictionary = GameData.WEAPONS[wid]
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(106, 44)
		var wsb := StyleBoxFlat.new()
		wsb.bg_color = Color(0.1, 0.12, 0.2, 0.9)
		wsb.border_width_left = 2
		wsb.border_width_right = 2
		wsb.border_width_top = 2
		wsb.border_width_bottom = 2
		wsb.border_color = Color(0.25, 0.28, 0.42)
		wsb.corner_radius_top_left = 5
		wsb.corner_radius_top_right = 5
		wsb.corner_radius_bottom_left = 5
		wsb.corner_radius_bottom_right = 5
		box.add_theme_stylebox_override("panel", wsb)
		w_hbox.add_child(box)

		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(vb)
		var name_l := _make_label("[%d] %s" % [wdef["key"], wdef["name"].split(" ")[0]], 11, wdef["color"])
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var ammo_l := _make_label("LOCKED", 10, Color(0.6, 0.65, 0.75))
		ammo_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(name_l)
		vb.add_child(ammo_l)
		_weapon_boxes[wid] = {"panel": box, "style": wsb, "name": name_l, "ammo": ammo_l}

	# Right: Score, Bananas, Objective
	var stats_vb := VBoxContainer.new()
	stats_vb.custom_minimum_size = Vector2(220, 0)
	stats_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(stats_vb)

	var top_r := HBoxContainer.new()
	stats_vb.add_child(top_r)
	_score_lbl = _make_label("SCORE 0", 13, Color(1.0, 0.92, 0.2))
	top_r.add_child(_score_lbl)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(sp2)
	_banana_lbl = _make_label("BANANAS: 0", 12, Color(1.0, 0.85, 0.1))
	top_r.add_child(_banana_lbl)

	_obj_lbl = _make_label("ACT 1 · KILLS 0/16", 12, Color(0.3, 1.0, 0.45))
	_obj_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_vb.add_child(_obj_lbl)

	# Top-right floating Combo / Style Rank badge
	_combo_lbl = _make_label("", 22, Color(1.0, 0.25, 0.85))
	_combo_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_combo_lbl.offset_left = -260
	_combo_lbl.offset_right = -16
	_combo_lbl.offset_top = 12
	_combo_lbl.offset_bottom = 52
	_combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_combo_lbl)

	# Pulsing "GO RIGHT ->" arcade prompt when stage exit unlocks
	_go_arrow = _make_label("STAGE CLEAR! ROLL RIGHT >>>", 24, Color(0.25, 1.0, 0.25))
	_go_arrow.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_go_arrow.offset_left = -430
	_go_arrow.offset_right = -18
	_go_arrow.offset_top = 52
	_go_arrow.offset_bottom = 92
	_go_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_go_arrow.visible = false
	add_child(_go_arrow)


func _build_boss_bar() -> void:
	_boss_panel = PanelContainer.new()
	_boss_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_panel.offset_left = 180
	_boss_panel.offset_right = -180
	_boss_panel.offset_top = 10
	_boss_panel.offset_bottom = 58
	_boss_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.04, 0.14, 0.88)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(1.0, 0.2, 0.75)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 6
	_boss_panel.add_theme_stylebox_override("panel", sb)
	add_child(_boss_panel)

	var vb := VBoxContainer.new()
	_boss_panel.add_child(vb)
	_boss_lbl = _make_label("KING BANANALATOR — PHASE 1", 14, Color(1.0, 0.88, 0.2))
	_boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_boss_lbl)
	_boss_bar = _make_bar(Color(1.0, 0.2, 0.55), 14)
	vb.add_child(_boss_bar)


func _build_intro_banner() -> void:
	_intro_panel = ColorRect.new()
	_intro_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_panel.color = Color(0.02, 0.03, 0.07, 0.82)
	_intro_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_panel.visible = false
	add_child(_intro_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_panel.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	center.add_child(vb)

	_intro_img = TextureRect.new()
	_intro_img.custom_minimum_size = Vector2(360, 220)
	_intro_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_intro_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_intro_img.visible = false
	vb.add_child(_intro_img)

	_intro_title = _make_label("ACT 1: MONKEY JUNGLE", 34, Color(0.25, 1.0, 0.35))
	_intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_intro_title)

	_intro_lore = _make_label("", 16, Color(0.95, 0.96, 1.0))
	_intro_lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_lore.autowrap_mode = TextServer.AUTOWRAP_WORD
	_intro_lore.custom_minimum_size = Vector2(680, 0)
	vb.add_child(_intro_lore)


func _build_shop_overlay() -> void:
	_shop_panel = ColorRect.new()
	_shop_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_panel.color = Color(0.03, 0.04, 0.09, 0.92)
	_shop_panel.visible = false
	add_child(_shop_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_panel.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	center.add_child(vb)

	var hdr := _make_label("BANANALATOR SCRAP SHOP — WHEELCHAIR UPGRADES", 26, Color(1.0, 0.9, 0.15))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	_shop_banana_lbl = _make_label("GOLDEN BANANAS: 0", 18, Color(0.3, 1.0, 0.45))
	_shop_banana_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_shop_banana_lbl)

	_shop_cards = HBoxContainer.new()
	_shop_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_shop_cards.add_theme_constant_override("separation", 14)
	vb.add_child(_shop_cards)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vb.add_child(btn_row)

	var heal_btn := _make_button("PATCH WHEELCHAIR (+40 HP · 3 BANANAS)", Color(0.25, 1.0, 0.35))
	heal_btn.pressed.connect(func() -> void:
		if GameData.bananas >= 3 and GameData.health < GameData.max_health:
			GameData.bananas -= 3
			GameData.health = mini(GameData.max_health, GameData.health + 40)
			AudioEngine.play_health_up()
			GameData.stats_changed.emit()
			open_shop()
	)
	btn_row.add_child(heal_btn)

	var next_btn := _make_button("LAUNCH NEXT ACT >>>", Color(0.0, 0.95, 1.0))
	next_btn.name = "ShopNextBtn"
	next_btn.pressed.connect(func() -> void:
		_shop_panel.visible = false
		shop_continue_pressed.emit()
	)
	btn_row.add_child(next_btn)


func _build_pause_overlay() -> void:
	_pause_panel = ColorRect.new()
	_pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.color = Color(0.02, 0.02, 0.06, 0.86)
	_pause_panel.visible = false
	add_child(_pause_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	center.add_child(vb)

	# Authentic July 2000 pause.bmp!
	var img := TextureRect.new()
	img.texture = load("res://assets/bg/pause.png")
	img.custom_minimum_size = Vector2(360, 260)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(img)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var b_res := _make_button("RESUME (P / START)", Color(0.25, 1.0, 0.35))
	b_res.name = "PauseResumeBtn"
	b_res.pressed.connect(func() -> void: resume_pressed.emit())
	row.add_child(b_res)

	var b_rst := _make_button("RESTART STAGE", Color(1.0, 0.85, 0.15))
	b_rst.pressed.connect(func() -> void: restart_pressed.emit())
	row.add_child(b_rst)

	var b_mnu := _make_button("MAIN MENU", Color(1.0, 0.3, 0.5))
	b_mnu.pressed.connect(func() -> void: menu_pressed.emit())
	row.add_child(b_mnu)


func _build_gameover_overlay() -> void:
	_gameover_panel = ColorRect.new()
	_gameover_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_panel.color = Color(0.03, 0.02, 0.06, 0.9)
	_gameover_panel.visible = false
	add_child(_gameover_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_panel.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	var img := TextureRect.new()
	img.texture = load("res://assets/bg/gameover.png")
	img.custom_minimum_size = Vector2(440, 300)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(img)

	_gameover_stats = _make_label("", 17, Color(1.0, 0.92, 0.25))
	_gameover_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_gameover_stats)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)

	var b_try := _make_button("TRY AGAIN", Color(0.25, 1.0, 0.35))
	b_try.name = "GameOverTryBtn"
	b_try.pressed.connect(func() -> void: restart_pressed.emit())
	row.add_child(b_try)

	var b_mnu := _make_button("MAIN MENU", Color(0.0, 0.9, 1.0))
	b_mnu.pressed.connect(func() -> void: menu_pressed.emit())
	row.add_child(b_mnu)


func _build_victory_overlay() -> void:
	_victory_panel = ColorRect.new()
	_victory_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_panel.color = Color(0.02, 0.04, 0.09, 0.94)
	_victory_panel.visible = false
	add_child(_victory_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_panel.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	center.add_child(vb)

	var title := _make_label("PLANET SIMIA-9 CONQUERED!", 34, Color(0.25, 1.0, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var sub := _make_label("Frodo blasted off the Alien Monkey Planet in a stolen starship!", 16, Color(0.9, 0.95, 1.0))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	var img := TextureRect.new()
	img.texture = load("res://assets/bg/credits.png")
	img.custom_minimum_size = Vector2(390, 265)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(img)

	_victory_stats = _make_label("", 16, Color(1.0, 0.92, 0.25))
	_victory_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_victory_stats)

	var b_mnu := _make_button("RETURN TO TITLE", Color(0.0, 0.95, 1.0))
	b_mnu.name = "VictoryMenuBtn"
	b_mnu.pressed.connect(func() -> void: menu_pressed.emit())
	vb.add_child(b_mnu)


func show_stage_intro(stage: Dictionary) -> void:
	_intro_title.text = "%s: %s" % [stage["code"], stage["name"]]
	_intro_title.add_theme_color_override("font_color", stage["accent"])
	_intro_lore.text = stage["lore"]
	if stage.has("intro_bg"):
		_intro_img.texture = load(stage["intro_bg"])
		_intro_img.visible = true
	else:
		_intro_img.visible = false
	_intro_panel.visible = true
	_intro_panel.modulate.a = 1.0
	var hold := 3.1 if stage.has("intro_bg") else 2.2
	var tw := create_tween()
	tw.tween_interval(hold)
	tw.tween_property(_intro_panel, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void: _intro_panel.visible = false)


func open_shop() -> void:
	_shop_panel.visible = true
	_shop_banana_lbl.text = "GOLDEN BANANAS: %d   |   HP: %d/%d" % [GameData.bananas, GameData.health, GameData.max_health]
	for child in _shop_cards.get_children():
		child.queue_free()

	var pool: Array[Dictionary] = []
	for u in GameData.UPGRADES:
		if not GameData.has_upgrade(u["id"]):
			pool.append(u)
	pool.shuffle()

	if pool.is_empty():
		_shop_cards.add_child(_make_label("ALL WHEELCHAIR UPGRADES MAXED OUT!", 20, Color(0.25, 1.0, 0.35)))
		return

	var shown := mini(3, pool.size())
	for i in range(shown):
		var upg: Dictionary = pool[i]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(250, 175)
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.09, 0.11, 0.19)
		csb.border_width_left = 2
		csb.border_width_right = 2
		csb.border_width_top = 2
		csb.border_width_bottom = 2
		csb.border_color = upg["color"]
		csb.corner_radius_top_left = 8
		csb.corner_radius_top_right = 8
		csb.corner_radius_bottom_left = 8
		csb.corner_radius_bottom_right = 8
		csb.content_margin_left = 12
		csb.content_margin_right = 12
		csb.content_margin_top = 12
		csb.content_margin_bottom = 12
		card.add_theme_stylebox_override("panel", csb)
		_shop_cards.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 8)
		card.add_child(cvb)

		var t := _make_label(upg["name"], 15, upg["color"])
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvb.add_child(t)

		var d := _make_label(upg["desc"], 13, Color(0.9, 0.92, 1.0))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cvb.add_child(d)

		var can_buy := GameData.bananas >= int(upg["cost"])
		var btn := _make_button("BUY · %d BANANAS" % upg["cost"], upg["color"] if can_buy else Color(0.4, 0.4, 0.45))
		btn.disabled = not can_buy
		var uid: String = upg["id"]
		btn.pressed.connect(func() -> void:
			if GameData.buy_upgrade(uid):
				AudioEngine.play_synth("unlock", 1.0, 1.1, -3.0)
				open_shop()
		)
		cvb.add_child(btn)

	var next_b := _shop_panel.find_child("ShopNextBtn", true, false) as Button
	if next_b != null:
		next_b.call_deferred("grab_focus")


func set_jet_fuel(cur: float, max_f: float) -> void:
	_jet_bar.max_value = max_f
	_jet_bar.value = cur


func set_objective(text: String, show_go_right: bool = false) -> void:
	_obj_lbl.text = text
	_go_arrow.visible = show_go_right


func _build_lore_toast() -> void:
	_lore_toast = PanelContainer.new()
	_lore_toast.position = Vector2(14, 62)
	_lore_toast.custom_minimum_size = Vector2(440, 68)
	_lore_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lore_toast.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.1, 0.08, 0.94)
	sb.border_width_left = 3
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.25, 1.0, 0.45)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_lore_toast.add_theme_stylebox_override("panel", sb)
	add_child(_lore_toast)

	var vb := VBoxContainer.new()
	_lore_toast.add_child(vb)
	_lore_toast_title = _make_label("", 12, Color(0.25, 1.0, 0.45))
	_lore_toast_body = _make_label("", 12, Color(0.92, 0.96, 1.0))
	_lore_toast_body.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(_lore_toast_title)
	vb.add_child(_lore_toast_body)


func show_lore_toast(title: String, text: String) -> void:
	_lore_toast_title.text = "DECODED: %s (+250)" % title
	_lore_toast_body.text = text
	_lore_toast.visible = true
	_lore_toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(4.5)
	tw.tween_property(_lore_toast, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void: _lore_toast.visible = false)


func update_named_boss_bar(boss_name: String, hp: float, max_hp: float) -> void:
	_boss_panel.visible = hp > 0.0
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp
	_boss_lbl.text = boss_name


func update_boss_bar(hp: float, max_hp: float, phase: int) -> void:
	_boss_panel.visible = hp > 0.0
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp
	_boss_lbl.text = "KING BANANALATOR — PHASE %d" % phase


func set_paused_ui(is_paused: bool) -> void:
	_pause_panel.visible = is_paused
	if is_paused:
		var b := _pause_panel.find_child("PauseResumeBtn", true, false) as Button
		if b != null:
			b.call_deferred("grab_focus")


func show_gameover() -> void:
	_gameover_stats.text = "SCORE: %d   |   HIGH SCORE: %d   |   APES BLASTED: %d" % [GameData.score, GameData.high_score, GameData.total_kills]
	_gameover_panel.visible = true
	var b := _gameover_panel.find_child("GameOverTryBtn", true, false) as Button
	if b != null:
		b.call_deferred("grab_focus")


func show_victory() -> void:
	_victory_stats.text = "FINAL SCORE: %d   |   APES BLASTED: %d   |   MAX COMBO: %d" % [GameData.score, GameData.total_kills, GameData.best_combo]
	_victory_panel.visible = true
	var b := _victory_panel.find_child("VictoryMenuBtn", true, false) as Button
	if b != null:
		b.call_deferred("grab_focus")


func refresh_hud() -> void:
	_hp_bar.max_value = GameData.max_health
	_hp_bar.value = GameData.health
	if GameData.coop_mode:
		_hp_lbl.text = "P1 %d · P2 %d" % [GameData.health, GameData.p2_health]
	else:
		_hp_lbl.text = "HP %d/%d" % [GameData.health, GameData.max_health]
	_lives_lbl.text = "LIVES x%d" % GameData.lives
	_score_lbl.text = "SCORE %d" % GameData.score
	_banana_lbl.text = "BANANAS: %d" % GameData.bananas

	for wid in GameData.WEAPON_ORDER:
		var box_info: Dictionary = _weapon_boxes[wid]
		var wdef: Dictionary = GameData.WEAPONS[wid]
		var wstate: Dictionary = GameData.weapons[wid]
		var style: StyleBoxFlat = box_info["style"]
		var ammo_l: Label = box_info["ammo"]
		var is_sel := (wid == GameData.active_weapon)

		if not wstate["have"]:
			style.border_color = Color(0.2, 0.22, 0.32)
			style.bg_color = Color(0.07, 0.08, 0.13, 0.7)
			ammo_l.text = "LOCKED"
			ammo_l.add_theme_color_override("font_color", Color(0.45, 0.48, 0.58))
		else:
			style.border_color = wdef["color"] if is_sel else Color(0.35, 0.4, 0.55)
			style.bg_color = Color(0.16, 0.2, 0.34, 0.98) if is_sel else Color(0.1, 0.12, 0.2, 0.9)
			ammo_l.text = "INF" if wdef["infinite"] else ("%d/%d" % [wstate["ammo"], wdef["max_ammo"]])
			ammo_l.add_theme_color_override("font_color", Color.WHITE if is_sel else Color(0.75, 0.8, 0.9))


func _on_combo_changed(combo: int, rank: String) -> void:
	if combo >= 2:
		_combo_lbl.text = "%d HIT COMBO! [%s]" % [combo, rank]
	else:
		_combo_lbl.text = ""


func _make_label(txt: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	return l


func _make_bar(fill_col: Color, h: int) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, h)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.14, 0.2)
	bg.corner_radius_top_left = 3
	bg.corner_radius_top_right = 3
	bg.corner_radius_bottom_left = 3
	bg.corner_radius_bottom_right = 3
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.corner_radius_top_left = 3
	fg.corner_radius_top_right = 3
	fg.corner_radius_bottom_left = 3
	fg.corner_radius_bottom_right = 3
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb


func _make_button(txt: String, accent: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.15, 0.26)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = accent
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", sb)
	var hb := sb.duplicate() as StyleBoxFlat
	hb.bg_color = Color(accent.r * 0.35, accent.g * 0.35, accent.b * 0.35, 0.95)
	b.add_theme_stylebox_override("hover", hb)
	var fb := hb.duplicate() as StyleBoxFlat
	fb.border_color = Color.WHITE
	b.add_theme_stylebox_override("focus", fb)
	return b
