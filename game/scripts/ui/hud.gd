extends CanvasLayer

## Deluxe 2026+ Arcade HUD, Boss HP Bar, Stage Intro Card,
## Bananalator Scrap Shop (Between-Stage Upgrades), Pause, Game Over, and Victory overlays.

signal shop_continue_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed
signal pause_toggle_requested
signal disconnect_continue_keyboard_pressed

var _hp_bar: ProgressBar
var _hp_lbl: Label
var _jet_bar: ProgressBar
var _partner_hp: ProgressBar
var _partner_jet: ProgressBar
var _partner_label: Label
var _lives_lbl: Label
var _score_lbl: Label
var _banana_lbl: Label
var _obj_lbl: Label
var _combo_lbl: Label
var _remake_badge: Label
var _mute_badge: PanelContainer
var _weapon_boxes: Dictionary = {}

# Boss bar
var _boss_panel: PanelContainer
var _boss_bar: ProgressBar
var _boss_notches: Control
var _boss_lbl: Label

# Overlays
var _intro_panel: Control
var _intro_title: Label
var _intro_lore: Label
var _intro_img: TextureRect
var _intro_tween: Tween = null
var _go_arrow: Label
var _regroup: Label

var _shop_panel: Control
var _shop_cards: HBoxContainer
var _shop_banana_lbl: Label
var _shop_receipt_lbl: Label
var _heal_btn: Button = null
var _undo_btn: Button = null
var _shop_offers: Array[Dictionary] = []
var _shop_bought: Array[Dictionary] = []
var _shop_free_repair_used := false

var _pause_panel: Control
var _pause_actor_lbl: Label
var _pause_seats_lbl: Label
var _pause_resume_btn: Button
var _pause_menu_btn: Button
var _disconnect_panel: Control
var _disconnect_title_lbl: Label
var _disconnect_seats_lbl: Label
var _disconnect_prompt_lbl: Label
var _disconnect_feedback_lbl: Label
var _disconnect_kb_btn: Button
var _gameover_panel: Control
var _gameover_stats: Label
var _victory_panel: Control
var _victory_stats: Label
var _lore_toast: PanelContainer
var _lore_toast_title: Label
var _lore_toast_body: Label
var _lore_tween: Tween = null


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()
	_build_boss_bar()
	_regroup = _make_label("Stay together", 18, Color("ffda46"))
	_regroup.position = Vector2(0, 370)
	_regroup.size = Vector2(960, 28)
	_regroup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_regroup.hide()
	add_child(_regroup)
	_build_intro_banner()
	_build_shop_overlay()
	_build_pause_overlay()
	_build_disconnect_overlay()
	_build_gameover_overlay()
	_build_victory_overlay()
	_build_lore_toast()

	GameData.stats_changed.connect(refresh_hud)
	GameData.settings_changed.connect(refresh_hud)
	GameData.weapon_changed.connect(_on_weapon_changed)
	GameData.combo_changed.connect(_on_combo_changed)
	refresh_hud()


func _exit_tree() -> void:
	if _intro_tween != null and is_instance_valid(_intro_tween):
		_intro_tween.kill()
		_intro_tween = null
	if _lore_tween != null and is_instance_valid(_lore_tween):
		_lore_tween.kill()
		_lore_tween = null
	if GameData.stats_changed.is_connected(refresh_hud):
		GameData.stats_changed.disconnect(refresh_hud)
	if GameData.settings_changed.is_connected(refresh_hud):
		GameData.settings_changed.disconnect(refresh_hud)
	if GameData.weapon_changed.is_connected(_on_weapon_changed):
		GameData.weapon_changed.disconnect(_on_weapon_changed)
	if GameData.combo_changed.is_connected(_on_combo_changed):
		GameData.combo_changed.disconnect(_on_combo_changed)


func _on_weapon_changed(_w: String) -> void:
	refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if (_pause_panel.visible and event is InputEventJoypadButton
			and event.pressed and event.button_index == JOY_BUTTON_B):
		if not SeatInput.is_device_active_for_current_mode(event.device):
			return
		get_viewport().set_input_as_handled()
		resume_pressed.emit()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("pause_game"):
			get_viewport().set_input_as_handled()
			pause_toggle_requested.emit()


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
	vitals.custom_minimum_size = Vector2(211 if GameData.coop_mode else 185, 0)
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

	var health_row := HBoxContainer.new()
	health_row.add_theme_constant_override("separation", 8)
	vitals.add_child(health_row)
	_hp_bar = _make_bar(Color(0.95, 0.2, 0.25), 11)
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	health_row.add_child(_hp_bar)

	var jet_row := HBoxContainer.new()
	jet_row.add_theme_constant_override("separation", 6)
	vitals.add_child(jet_row)
	jet_row.add_child(_make_label("JET", 10, Color(0.0, 0.95, 1.0)))
	_jet_bar = _make_bar(Color(0.0, 0.9, 1.0), 8)
	_jet_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jet_row.add_child(_jet_bar)
	if GameData.coop_mode:
		_hp_lbl.add_theme_color_override("font_color", Color("ffe633"))
		_partner_label = _make_label("P2 100", 12, Color("44f8ff"))
		_partner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp_row.add_child(gap)
		hp_row.add_child(_partner_label)
		_partner_hp = _make_bar(Color("ff5368"), 11)
		_partner_hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		health_row.add_child(_partner_hp)
		_partner_jet = _make_bar(Color("49e8fc"), 8)
		_partner_jet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		jet_row.add_child(_partner_jet)
		jet_row.add_child(_make_label("JET", 10, Color("49e8fc")))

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

	# Top-left crisp Modern Remake mode badge (never overlaps Boss bar at x=180 or Lore toast at y=62!)
	var badge_box := PanelContainer.new()
	badge_box.position = Vector2(12, 10)
	badge_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.05, 0.08, 0.14, 0.84)
	bsb.border_width_left = 2
	bsb.border_width_right = 1
	bsb.border_width_top = 1
	bsb.border_width_bottom = 1
	bsb.border_color = Color(0.25, 1.0, 0.45, 0.85)
	bsb.corner_radius_top_left = 4
	bsb.corner_radius_top_right = 4
	bsb.corner_radius_bottom_left = 4
	bsb.corner_radius_bottom_right = 4
	bsb.content_margin_left = 8
	bsb.content_margin_right = 8
	bsb.content_margin_top = 3
	bsb.content_margin_bottom = 3
	badge_box.add_theme_stylebox_override("panel", bsb)
	add_child(badge_box)

	_remake_badge = _make_label("2026+ MODERN REMAKE", 11, Color(0.25, 1.0, 0.45))
	_remake_badge.name = "RemakeModeBadge"
	badge_box.add_child(_remake_badge)

	_mute_badge = PanelContainer.new()
	_mute_badge.name = "MuteBadge"
	_mute_badge.position = Vector2(12, 36)
	_mute_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mute_badge.visible = _is_audio_muted()
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.14, 0.05, 0.06, 0.88)
	msb.border_width_left = 2
	msb.border_width_right = 1
	msb.border_width_top = 1
	msb.border_width_bottom = 1
	msb.border_color = Color(1.0, 0.65, 0.2, 0.9)
	msb.set_corner_radius_all(4)
	msb.content_margin_left = 8
	msb.content_margin_right = 8
	msb.content_margin_top = 2
	msb.content_margin_bottom = 2
	_mute_badge.add_theme_stylebox_override("panel", msb)
	_mute_badge.add_child(_make_label("AUDIO MUTED", 10, Color(1.0, 0.72, 0.24)))
	add_child(_mute_badge)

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
	_go_arrow.offset_top = 62
	_go_arrow.offset_bottom = 102
	_go_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_go_arrow.visible = false
	add_child(_go_arrow)


func _build_boss_bar() -> void:
	_boss_panel = PanelContainer.new()
	_boss_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_panel.offset_left = 184
	_boss_panel.offset_right = -268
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
	_boss_notches = Control.new()
	_boss_notches.name = "BossPhaseNotches"
	_boss_notches.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_notches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_notches.visible = false
	_boss_notches.draw.connect(func() -> void:
		var sz := _boss_notches.size
		for frac in [0.33, 0.66]:
			var nx := sz.x * float(frac)
			_boss_notches.draw_line(Vector2(nx, 0.0), Vector2(nx, sz.y), Color(1.0, 0.9, 0.25, 0.95), 2.0)
	)
	_boss_bar.add_child(_boss_notches)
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

	_shop_receipt_lbl = _make_label("", 13, Color(0.0, 0.96, 1.0))
	_shop_receipt_lbl.name = "ShopReceiptLabel"
	_shop_receipt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_shop_receipt_lbl)

	_shop_cards = HBoxContainer.new()
	_shop_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_shop_cards.add_theme_constant_override("separation", 14)
	vb.add_child(_shop_cards)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vb.add_child(btn_row)

	var heal_btn := _make_button("FREE REPAIR (+40 HP)")
	heal_btn.name = "ShopHealBtn"
	_heal_btn = heal_btn
	heal_btn.pressed.connect(func() -> void:
		var needs_heal := (GameData.health < GameData.max_health) or (GameData.coop_mode and GameData.p2_health < GameData.max_health)
		var repair_cost := 0 if not _shop_free_repair_used else 3
		if needs_heal and GameData.bananas >= repair_cost:
			GameData.bananas -= repair_cost
			_shop_free_repair_used = true
			GameData.health = mini(GameData.max_health, GameData.health + 40)
			if GameData.coop_mode:
				GameData.p2_health = mini(GameData.max_health, GameData.p2_health + 40)
			AudioEngine.play_health_up()
			GameData.stats_changed.emit()
			open_shop(false)
	)
	btn_row.add_child(heal_btn)

	_undo_btn = _make_button("UNDO LAST BUY")
	_undo_btn.name = "ShopUndoBtn"
	_undo_btn.visible = false
	_undo_btn.disabled = true
	_undo_btn.pressed.connect(func() -> void:
		if _shop_bought.is_empty():
			return
		var last: Dictionary = _shop_bought.pop_back()
		if GameData.refund_upgrade(str(last.get("id", "")), int(last.get("prev_hp", 100)), int(last.get("prev_p2_hp", 100))):
			AudioEngine.play_synth("punch", 0.85, 0.95, -8.0)
			open_shop(false)
	)
	btn_row.add_child(_undo_btn)

	var next_btn := _make_button("LAUNCH NEXT ACT >>>")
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
	img.custom_minimum_size = Vector2(360, 240)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(img)

	_pause_actor_lbl = _make_label("PAUSED", 18, Color("#fff7dc"))
	_pause_actor_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_pause_actor_lbl)

	_pause_seats_lbl = _make_label("P1: KEYBOARD", 15, Color("#b5c0d5"))
	_pause_seats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_pause_seats_lbl)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	_pause_resume_btn = _make_button("RESUME (P / START)")
	_pause_resume_btn.name = "PauseResumeBtn"
	_pause_resume_btn.pressed.connect(func() -> void: resume_pressed.emit())
	row.add_child(_pause_resume_btn)

	var b_rst := _make_button("RESTART STAGE")
	b_rst.name = "PauseRestartBtn"
	b_rst.pressed.connect(func() -> void: restart_pressed.emit())
	row.add_child(b_rst)

	_pause_menu_btn = _make_button(_menu_destination())
	_pause_menu_btn.name = "PauseMenuBtn"
	_pause_menu_btn.pressed.connect(func() -> void: menu_pressed.emit())
	row.add_child(_pause_menu_btn)


func _build_disconnect_overlay() -> void:
	_disconnect_panel = ColorRect.new()
	_disconnect_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_disconnect_panel.color = Color(0.02, 0.02, 0.07, 0.92)
	_disconnect_panel.visible = false
	add_child(_disconnect_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_disconnect_panel.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.16, 0.98)
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(1.0, 0.72, 0.12)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	_disconnect_title_lbl = _make_label("CONTROLLER DISCONNECTED", 24, Color(1.0, 0.35, 0.25))
	_disconnect_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_disconnect_title_lbl)

	_disconnect_seats_lbl = _make_label("P1: KEYBOARD · P2: DISCONNECTED", 14, Color(1.0, 0.9, 0.25))
	_disconnect_seats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_disconnect_seats_lbl)

	_disconnect_prompt_lbl = _make_label("PRESS ANY BUTTON ON A CONTROLLER TO ASSIGN", 16, Color(0.0, 0.96, 1.0))
	_disconnect_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_disconnect_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(_disconnect_prompt_lbl)

	_disconnect_feedback_lbl = _make_label("", 13, Color(1.0, 0.62, 0.2))
	_disconnect_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_disconnect_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_disconnect_feedback_lbl.custom_minimum_size = Vector2(600, 24)
	vb.add_child(_disconnect_feedback_lbl)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)

	_disconnect_kb_btn = _make_button("CONTINUE ON KEYBOARD")
	_disconnect_kb_btn.name = "DisconnectKeyboardBtn"
	_disconnect_kb_btn.pressed.connect(func() -> void: disconnect_continue_keyboard_pressed.emit())
	row.add_child(_disconnect_kb_btn)

	var b_mnu := _make_button(_menu_destination())
	b_mnu.name = "DisconnectMenuBtn"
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
	img.name = "GameOverArt"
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

	var b_try := _make_button("TRY AGAIN")
	b_try.name = "GameOverTryBtn"
	b_try.pressed.connect(func() -> void:
		_gameover_panel.hide()
		restart_pressed.emit()
	)
	row.add_child(b_try)

	var b_mnu := _make_button(_menu_destination())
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

	var b_mnu := _make_button("RETURN TO TITLE")
	b_mnu.name = "VictoryMenuBtn"
	b_mnu.pressed.connect(func() -> void: menu_pressed.emit())
	vb.add_child(b_mnu)


func hide_stage_intro() -> void:
	if _intro_tween != null and is_instance_valid(_intro_tween):
		_intro_tween.kill()
		_intro_tween = null
	if _intro_panel != null:
		_intro_panel.visible = false
		_intro_panel.modulate.a = 0.0


func show_stage_intro(stage: Dictionary) -> void:
	if _intro_tween != null and is_instance_valid(_intro_tween):
		_intro_tween.kill()
		_intro_tween = null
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
	_intro_tween = create_tween()
	_intro_tween.tween_interval(hold)
	_intro_tween.tween_property(_intro_panel, "modulate:a", 0.0, 0.5)
	_intro_tween.tween_callback(func() -> void: _intro_panel.visible = false)


static func compute_act_rank(elapsed: float, parries: int, close_calls: int, sockets: int, assists: int) -> String:
	var ml := Engine.get_main_loop() as SceneTree
	var gd: Node = ml.root.get_node_or_null("GameData") if ml != null else null
	if gd != null and gd.has_method("compute_act_rank"):
		return str(gd.call("compute_act_rank", elapsed, parries, close_calls, sockets, assists))
	return "C"


func open_shop(reset_session: bool = true) -> void:
	_shop_panel.visible = true
	if reset_session:
		_shop_bought.clear()
		_shop_free_repair_used = false
		var pool: Array[Dictionary] = []
		for u in GameData.UPGRADES:
			if not GameData.has_upgrade(u["id"]):
				pool.append(u)
		if GameData.deterministic_seed_enabled:
			var shop_rng := GameData.make_rng(GameData.stage_index * 131 + GameData.owned_upgrades.size() * 37 + GameData.bananas * 7 + 911)
			for i in range(pool.size() - 1, 0, -1):
				var j := shop_rng.randi_range(0, i)
				var tmp: Dictionary = pool[i]
				pool[i] = pool[j]
				pool[j] = tmp
		else:
			pool.shuffle()
		_shop_offers = pool.slice(0, mini(3, pool.size()))

	if GameData.coop_mode:
		_shop_banana_lbl.text = "GOLDEN BANANAS: %d   |   P1 HP: %d/%d   |   P2 HP: %d/%d" % [GameData.bananas, GameData.health, GameData.max_health, GameData.p2_health, GameData.max_health]
	else:
		_shop_banana_lbl.text = "GOLDEN BANANAS: %d   |   HP: %d/%d" % [GameData.bananas, GameData.health, GameData.max_health]
	if _shop_receipt_lbl != null:
		var act_rank := compute_act_rank(GameData.act_elapsed, GameData.act_parries, GameData.act_close_calls, GameData.act_sockets, GameData.act_team_assists)
		_shop_receipt_lbl.text = "ACT RECEIPT  ·  %.1fs  ·  PARRIES %d  ·  CLOSE CALLS %d  ·  SOCKETS %d  ·  ASSISTS %d  ·  RANK %s" % [GameData.act_elapsed, GameData.act_parries, GameData.act_close_calls, GameData.act_sockets, GameData.act_team_assists, act_rank]
	for child in _shop_cards.get_children():
		_shop_cards.remove_child(child)
		child.queue_free()
	if _heal_btn != null:
		var needs_heal := (GameData.health < GameData.max_health) or (GameData.coop_mode and GameData.p2_health < GameData.max_health)
		_heal_btn.text = "FREE REPAIR (+40 HP)" if not _shop_free_repair_used else "PATCH WHEELCHAIR (+40 HP · 3 BANANAS)"
		_heal_btn.disabled = not needs_heal or (_shop_free_repair_used and GameData.bananas < 3)
	if _undo_btn != null:
		_undo_btn.visible = not _shop_bought.is_empty()
		_undo_btn.disabled = _shop_bought.is_empty()

	var displayed: Array[Dictionary] = []
	for u in _shop_offers:
		if not GameData.has_upgrade(u["id"]):
			displayed.append(u)

	if displayed.is_empty():
		var msg := "ALL OFFERED UPGRADES EQUIPPED!" if not _shop_offers.is_empty() else "ALL WHEELCHAIR UPGRADES MAXED OUT!"
		_shop_cards.add_child(_make_label(msg, 20, Color(0.25, 1.0, 0.35)))
	else:
		for upg in displayed:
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
			var btn := _make_button("BUY · %d BANANAS" % upg["cost"])
			btn.name = "ShopBuyBtn_%s" % str(upg["id"])
			btn.disabled = not can_buy
			var uid: String = upg["id"]
			btn.pressed.connect(func() -> void:
				var prev_hp := GameData.health
				var prev_p2 := GameData.p2_health
				if GameData.buy_upgrade(uid):
					_shop_bought.append({"id": uid, "prev_hp": prev_hp, "prev_p2_hp": prev_p2})
					AudioEngine.play_synth("unlock", 1.0, 1.1, -3.0)
					open_shop(false)
			)
			cvb.add_child(btn)

	var next_b := _shop_panel.find_child("ShopNextBtn", true, false) as Button
	if next_b != null:
		next_b.text = "RACE TO THE CITY" if GameData.stage_index == 1 else "LAUNCH NEXT ACT >>>"
		next_b.grab_focus()
		next_b.call_deferred("grab_focus")


func show_regroup(active: bool) -> void:
	_regroup.visible = active


func set_jet_fuel(cur: float, max_f: float) -> void:
	_jet_bar.max_value = max_f
	_jet_bar.value = cur


func set_partner_fuel(cur: float, max_f: float) -> void:
	if _partner_jet:
		_partner_jet.max_value = max_f
		_partner_jet.value = cur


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
	if _lore_tween != null and is_instance_valid(_lore_tween):
		_lore_tween.kill()
		_lore_tween = null
	_lore_toast_title.text = "DECODED: %s (+250)" % title
	_lore_toast_body.text = text
	_lore_toast.visible = true
	_lore_toast.modulate.a = 1.0
	_lore_tween = create_tween()
	_lore_tween.tween_interval(4.5)
	_lore_tween.tween_property(_lore_toast, "modulate:a", 0.0, 0.6)
	_lore_tween.tween_callback(func() -> void: _lore_toast.visible = false)


func update_named_boss_bar(boss_name: String, hp: float, max_hp: float) -> void:
	_boss_panel.visible = hp > 0.0
	_boss_notches.visible = false
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp
	_boss_lbl.text = boss_name


func update_boss_bar(hp: float, max_hp: float, phase: int) -> void:
	_boss_panel.visible = hp > 0.0
	_boss_notches.visible = true
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp
	_boss_lbl.text = "KING BANANALATOR — PHASE %d" % phase


func set_paused_ui(is_paused: bool, actor_text: String = "", seats_text: String = "") -> void:
	_pause_panel.visible = is_paused
	if is_paused:
		_pause_actor_lbl.text = actor_text if actor_text != "" else "PAUSED"
		_pause_seats_lbl.text = seats_text
		if _pause_resume_btn != null:
			_pause_resume_btn.grab_focus()
			_pause_resume_btn.call_deferred("grab_focus")


func refresh_pause_seat_status(seats_text: String) -> void:
	if _pause_seats_lbl != null:
		_pause_seats_lbl.text = seats_text


func show_disconnect_prompt(seat: int, device_id: int, seats_text: String) -> void:
	_disconnect_title_lbl.text = "P%d CONTROLLER DISCONNECTED (PAD #%d)" % [seat + 1, device_id]
	_disconnect_seats_lbl.text = seats_text
	_disconnect_prompt_lbl.text = "PRESS ANY BUTTON ON A CONTROLLER TO ASSIGN TO P%d" % (seat + 1)
	_disconnect_feedback_lbl.text = ""
	_disconnect_panel.visible = true
	if _disconnect_kb_btn != null:
		_disconnect_kb_btn.grab_focus()
		_disconnect_kb_btn.call_deferred("grab_focus")


func set_disconnect_feedback(msg: String) -> void:
	if _disconnect_feedback_lbl != null:
		_disconnect_feedback_lbl.text = msg


func hide_disconnect_prompt() -> void:
	if _disconnect_panel != null:
		_disconnect_panel.visible = false
	if _disconnect_feedback_lbl != null:
		_disconnect_feedback_lbl.text = ""


func is_pause_open() -> bool:
	return _pause_panel != null and _pause_panel.visible


func is_shop_open() -> bool:
	return _shop_panel != null and _shop_panel.visible


func is_disconnect_open() -> bool:
	return _disconnect_panel != null and _disconnect_panel.visible


func is_gameover_or_victory_open() -> bool:
	return (_gameover_panel != null and _gameover_panel.visible) or (_victory_panel != null and _victory_panel.visible)


func get_pause_actor_text() -> String:
	return _pause_actor_lbl.text if _pause_actor_lbl != null else ""


func get_pause_seats_text() -> String:
	return _pause_seats_lbl.text if _pause_seats_lbl != null else ""


func get_pause_resume_button() -> Button:
	return _pause_resume_btn


func get_pause_menu_button() -> Button:
	return _pause_menu_btn


func get_shop_next_button() -> Button:
	return _shop_panel.find_child("ShopNextBtn", true, false) as Button if _shop_panel != null else null


func get_objective_text() -> String:
	return _obj_lbl.text if _obj_lbl != null else ""


func get_remake_badge_text() -> String:
	return _remake_badge.text if _remake_badge != null else ""


func is_stage_intro_visible() -> bool:
	return _intro_panel != null and _intro_panel.visible


func get_disconnect_feedback_text() -> String:
	return _disconnect_feedback_lbl.text if _disconnect_feedback_lbl != null else ""


func show_practice_clear() -> void:
	_gameover_stats.text = "%s CLEARED   /   Practice score %d" % [
		GameData.get_current_stage().code, GameData.score
	]
	_gameover_panel.find_child("GameOverArt", true, false).hide()
	_gameover_panel.show()
	_gameover_panel.find_child("GameOverTryBtn", true, false).grab_focus()


func show_gameover() -> void:
	_gameover_panel.find_child("GameOverArt", true, false).show()
	if GameData.endless_mode:
		if GameData.endless_overclock_waves > 0:
			_gameover_stats.text = "WAVE %d (%d× OVERCLOCK)   |   SCORE: %d   |   APES BLASTED: %d" % [
				GameData.endless_wave, GameData.endless_overclock_waves, GameData.score, GameData.total_kills
			]
		else:
			_gameover_stats.text = "WAVE %d   |   SCORE: %d   |   HIGH SCORE: %d   |   APES BLASTED: %d" % [
				GameData.endless_wave, GameData.score, GameData.high_score, GameData.total_kills
			]
	else:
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


func _is_audio_muted() -> bool:
	return (GameData.sfx_volume <= 0.01 or not AudioEngine.sfx_enabled) and (GameData.music_volume <= 0.01 or not AudioEngine.music_enabled)


func refresh_hud() -> void:
	if _mute_badge != null:
		_mute_badge.visible = _is_audio_muted()
	var low_cut := int(GameData.max_health * 0.25)
	var p1_low := GameData.health > 0 and GameData.health <= low_cut
	_hp_bar.max_value = GameData.max_health
	_hp_bar.value = GameData.health
	if _partner_hp:
		var p2_low := GameData.p2_health > 0 and GameData.p2_health <= low_cut
		_hp_lbl.text = "P1 %d%s" % [GameData.health, " !" if p1_low else ""]
		_hp_lbl.add_theme_color_override("font_color", Color("ff6b35") if p1_low else Color("ffe633"))
		_partner_label.text = "P2 %d%s" % [GameData.p2_health, " !" if p2_low else ""]
		_partner_label.add_theme_color_override("font_color", Color("ff6b35") if p2_low else Color("44f8ff"))
		_partner_hp.max_value = GameData.max_health
		_partner_hp.value = GameData.p2_health
	else:
		_hp_lbl.text = "HP %d/%d%s" % [GameData.health, GameData.max_health, " !" if p1_low else ""]
		_hp_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.2) if p1_low else Color(1.0, 0.32, 0.32))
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


func _menu_destination() -> String:
	if GameData.practice_mode:
		return "STAGE PRACTICE"
	return "ARCADE" if GameData.endless_mode else "MAIN MENU"


func _make_button(txt: String) -> Button:
	return preload("res://scripts/ui/menu_style.gd").button(txt, 15, true)
