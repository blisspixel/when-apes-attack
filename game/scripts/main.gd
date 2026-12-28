extends Node

const Field := preload("res://scripts/ui/field_tests.gd")
const Menu := preload("res://scripts/ui/menu_style.gd")
const Preview := preload("res://scripts/ui/rally_preview.gd")
const Rally := preload("res://scripts/modes/kart_race.gd")
const Deluxe := preload("res://scripts/modes/deluxe_game.gd")
const Museum := preload("res://scripts/modes/classic_museum.gd")
const PadDiagnostics := preload("res://scripts/ui/pad_diagnostics.gd")
const PlaytestNote := preload("res://scripts/autoload/playtest_note.gd")
const COVER := preload("res://assets/arcade/cover.png")
const ORIGINAL := preload("res://assets/bg/title.png")

var _editor := preload("res://scripts/ui/control_editor.gd").new()
var _active_scene: Node = null
var _menu_layer: CanvasLayer
var _menu_root: ColorRect
var _home: Control
var _poster: TextureRect
var _caption: Label
var _titles: VBoxContainer
var _title_focus: Button
var _arcade_focus := "DeliverySoloBtn"
var _back_action: Callable
var _sub_panel: Control
var _hint_lbl: Label
var _play_btn: Button
var _coop_btn: Button
var _continue_btn: Button
var _modes_btn: Button
var _crt_rect: ColorRect
var _crt_mat: ShaderMaterial
var _andrew_overlay: TextureRect
var _andrew_badge: Label
var _andrew_tween: Tween = null
var _typed_secret: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if ("--verify-chapter" in args or "--verify-reopen" in args) and GameData.is_player_save():
		printerr("Supply a scratch --save-path outside the player profile.")
		get_tree().quit(2)
		return
	if not GameData.Guard.safe_outputs(args, GameData.save_path):
		printerr("Choose receipt paths outside the profile with new, separate filenames.")
		get_tree().quit(2)
		return
	_build_menu_ui()
	_build_global_fx_layer()
	GameData.andrew_mode_triggered.connect(_on_andrew_mode)
	GameData.input_device_changed.connect(_update_hint_strip)
	GameData.settings_changed.connect(
		func() -> void: _crt_mat.set_shader_parameter("enabled", GameData.crt_enabled)
	)
	get_window().size_changed.connect(_sync_fullscreen_label)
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
	else:
		var trial_slug := _read_trial_arg(args)
		if trial_slug != "":
			call_deferred("_launch_trial_slug", trial_slug)


func _read_trial_arg(args: PackedStringArray) -> String:
	for i in args.size():
		var a := args[i]
		if a.begins_with("--trial="):
			return a.substr("--trial=".length()).strip_edges().to_lower()
		if a == "--trial" and i + 1 < args.size():
			return args[i + 1].strip_edges().to_lower()
	return ""


func _launch_trial_slug(slug: String) -> void:
	var relay := preload("res://scripts/modes/special_delivery.gd")
	match slug:
		"switch_belt":
			_start_special_delivery(false, relay.Trial.SWITCH)
		"open_belt":
			_start_special_delivery(false, relay.Trial.OPEN)
		"loading_bay":
			_start_special_delivery(false, relay.Trial.TOY)
		"handoff":
			_start_special_delivery(false, relay.Trial.HANDOFF)
		"power_steal":
			_start_special_delivery(false, relay.Trial.STEAL)
		"tree_cup_spring":
			_start_tree_cup(false, false)
		"tree_cup_plain":
			_start_tree_cup(false, true)
		"truck_chase":
			Field.chase(self, false)
		"last_post":
			Field._post(self, false, true)
		"original":
			_start_museum()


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
	var shots := preload("res://scripts/tests/screenshot_capture.gd").new()
	add_child(shots)
	await shots.run(self)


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
	if _editor.handle(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			get_viewport().set_input_as_handled()
			_toggle_fullscreen()
			return
	if not _menu_layer.visible or not _sub_panel.visible:
		return
	var back: bool = (
		event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
	)
	if back or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_sub_panel()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if _active_scene != null and _active_scene.get_script() != Deluxe:
			return
		if event.unicode >= 97 and event.unicode <= 122:
			_typed_secret += char(event.unicode)
			if _typed_secret.length() > 12:
				_typed_secret = _typed_secret.right(12)
			if _typed_secret.ends_with("andrew"):
				_typed_secret = ""
				GameData.activate_andrew_mode()


func _sync_fullscreen_label() -> void:
	if _menu_layer != null and _menu_layer.visible and _sub_panel != null and _sub_panel.visible:
		var btn := _sub_panel.find_child("fullscreen", true, false)
		if btn:
			btn.get_node("Detail").text = _setting_text("fullscreen")


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_sync_fullscreen_label()


func _build_menu_ui() -> void:
	_menu_layer = CanvasLayer.new()
	_menu_layer.layer = 5
	add_child(_menu_layer)
	_menu_root = ColorRect.new()
	_menu_root.color = Menu.INK
	_menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_layer.add_child(_menu_root)
	_home = Control.new()
	_home.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_root.add_child(_home)
	_sub_panel = Control.new()
	_sub_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_root.add_child(_sub_panel)

	_poster = _make_poster(_home, COVER)
	_poster.name = "TitlePoster"
	_caption = _caption_under(_home)
	_hint_lbl = Menu.label(_menu_root, "", 14, Menu.NOTE)
	_hint_lbl.position = Vector2(505, 492)
	_hint_lbl.size = Vector2(440, 32)

	_titles = _options_beside(_home)
	_continue_btn = _title_option("ContinueCampaignBtn", "CONTINUE", "", _resume_options)
	_play_btn = _title_option("CampaignStartBtn", "CAMPAIGN", "1 player", _new_campaign.bind(false))
	_coop_btn = _title_option("CoopStartBtn", "COUCH CO-OP", "2 players", _new_campaign.bind(true))
	_modes_btn = _title_option("ModeSelectBtn", "ARCADE", "1 or 2 players", _open_arcade)
	_title_option("MuseumStartBtn", "PLAY ORIGINAL", "July 2000", _start_museum)
	_title_option("StageSelectBtn", "STAGE PRACTICE", "Solo", _open_stage_select)
	var gap := Control.new()
	gap.custom_minimum_size.y = 12
	_titles.add_child(gap)
	_title_option("ControlsBtn", "CONTROLS", "", _open_controls, 17)
	_title_option("SettingsBtn", "SETTINGS", "", _open_settings, 17)
	_title_option("CreditsBtn", "CAMP CREDITS", "", _open_credits_controls, 17)
	var quit_btn := _title_option("QuitBtn", "QUIT GAME", "", get_tree().quit, 17)
	if OS.has_feature("web"):
		quit_btn.hide()


func _make_poster(parent: Control, art: Texture2D) -> TextureRect:
	var poster := TextureRect.new()
	poster.position = Vector2(24, 20)
	poster.size = Vector2(452, 452)
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	poster.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	poster.texture = art
	parent.add_child(poster)
	return poster


func _caption_under(parent: Control) -> Label:
	var line := Menu.label(parent, "", 15, Menu.PAPER)
	line.position = Vector2(12, 476)
	line.size = Vector2(476, 58)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return line


func _options_beside(parent: Control) -> VBoxContainer:
	var list := VBoxContainer.new()
	list.position = Vector2(527, 16)
	list.size = Vector2(398, 460)
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("separation", 5)
	parent.add_child(list)
	return list


func _title_option(id: String, copy: String, tag: String, action: Callable, px := 24) -> Button:
	var b := Menu.option(_titles, id, copy, action, px)
	if tag != "" or id == "ContinueCampaignBtn":
		Menu.detail(b, tag)
	var cursor := TextureRect.new()
	cursor.texture = preload("res://assets/arcade/crown_banana.png")
	cursor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cursor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	cursor.position = Vector2(-41, -22)
	cursor.size = Vector2(44, 44)
	b.add_child(cursor)
	cursor.hide()
	b.focus_entered.connect(cursor.show)
	b.focus_exited.connect(cursor.hide)
	b.focus_entered.connect(_describe_title.bind(b))
	return b


func _describe_title(b: Button) -> void:
	_title_focus = b
	_poster.texture = ORIGINAL if b.name == "MuseumStartBtn" else COVER
	match b.name:
		"ContinueCampaignBtn":
			var cp := GameData.campaign_checkpoint
			_caption.text = "%s\n1 or 2 players   /   Score %d" % [cp.stage_name, cp.score]
		"CampaignStartBtn", "CoopStartBtn":
			_caption.text = "Chase the King from the jungle to orbit."
			if b == _coop_btn:
				_caption.text = "Play the campaign together on one screen."
			if GameData.has_resumable_checkpoint():
				_caption.text = (
					"Start a new campaign together."
					if b == _coop_btn
					else "Start a new solo campaign."
				)
			if GameData.high_score > 0:
				_caption.text += (
					"\nHigh score %d     Best combo %d" % [GameData.high_score, GameData.best_combo]
				)
		"ModeSelectBtn":
			_caption.text = "Race, serve, deliver or survive.\nBenchmark your machine."
		"MuseumStartBtn":
			_caption.text = "DigiPen Summer Camp   /   July 28, 2000\nOne player. Separate from Campaign."
		"StageSelectBtn":
			_caption.text = (
				"Try any act without changing your save.\n%d of 6 acts cleared in Campaign."
				% GameData.cleared_stages.size()
			)
		"ControlsBtn":
			_caption.text = "Keyboard, mouse and controller layouts."
		"SettingsBtn":
			_caption.text = "Display, movement, aim and sound."
		"CreditsBtn":
			_caption.text = "The July 2000 crew and their original controls."
		"QuitBtn":
			_caption.text = "Exit to desktop."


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
	if _active_scene != null:
		# A paused act can otherwise run one frame on the restored campaign.
		if GameData.practice_mode:
			_active_scene.process_mode = Node.PROCESS_MODE_DISABLED
		_active_scene.queue_free()
		_active_scene = null
	GameData.end_practice()
	_andrew_badge.visible = GameData.andrew_mode
	Juice.reset()
	get_tree().paused = false
	_menu_layer.show()
	_crt_rect.hide()
	AudioEngine.play_music("menu")
	_continue_btn.visible = GameData.has_resumable_checkpoint()
	if _continue_btn.visible:
		_continue_btn.get_node("Detail").text = GameData.campaign_checkpoint.stage_code
	_play_btn.text = "NEW CAMPAIGN" if _continue_btn.visible else "CAMPAIGN"
	_coop_btn.text = "NEW CO-OP" if _continue_btn.visible else "COUCH CO-OP"
	_show_home(_continue_btn if _continue_btn.visible else _play_btn)


func _show_home(target: Button) -> void:
	_sub_panel.hide()
	_home.show()
	_update_hint_strip(GameData.using_gamepad)
	var buttons := _titles.get_children().filter(
		func(b: Node) -> bool: return b is Button and b.visible
	)
	Menu.column(buttons, target)
	_play_btn.focus_neighbor_right = _coop_btn.get_path()
	_coop_btn.focus_neighbor_left = _play_btn.get_path()


func _update_hint_strip(is_gamepad: bool) -> void:
	var centred := _sub_panel.visible and not _sub_panel.has_node("RoadPreview")
	_hint_lbl.position.x = 260 if centred else 505
	if GameData.last_save_load_status == "unsupported_format":
		_hint_lbl.text = "Newer save detected. Changes will not be saved."
		return
	if is_gamepad:
		_hint_lbl.text = (
			"D-pad   Move      A   Select" + ("      B   Back" if _sub_panel.visible else "")
		)
	else:
		_hint_lbl.text = (
			"Arrows   Move      Enter   Select" + ("      Esc   Back" if _sub_panel.visible else "")
		)
	if OS.has_feature("web") and not _sub_panel.visible:
		_hint_lbl.text += "   ·   Saves stay in this browser"


func _new_campaign(coop: bool) -> void:
	var start := _start_deluxe.bind(0, false, coop)
	if coop:
		start = _choose_coop_seat.bind(start)
	if not GameData.has_resumable_checkpoint():
		start.call()
		return
	var box := _page("Start a new campaign?")
	var cp := GameData.campaign_checkpoint
	Menu.label(
		box,
		(
			"This will replace your %s checkpoint.\n%s   /   Score %d"
			% [cp.stage_code, cp.stage_name, cp.score]
		),
		18
	)
	var keep := Menu.option(box, "KeepBtn", "Keep my checkpoint", _close_sub_panel)
	var copy := "Start over together" if coop else "Start over solo"
	var replace := Menu.option(box, "ReplaceBtn", copy, start)
	Menu.column([keep, replace])


func _start_deluxe(start_stage: int, is_endless: bool, is_coop: bool = false) -> void:
	GameData.reset_run(start_stage, is_endless, is_coop)
	_launch_deluxe()


func _resume_options() -> void:
	var cp := GameData.campaign_checkpoint
	var box := _page("Continue   /   " + cp.stage_code)
	Menu.label(box, "%s    /    Score %d" % [cp.stage_name, cp.score], 18)
	var solo := Menu.option(box, "SoloBtn", "Continue solo", _start_deluxe_checkpoint.bind(false))
	var play := _choose_coop_seat.bind(_start_deluxe_checkpoint.bind(true))
	var pair := Menu.option(box, "TogetherBtn", "Continue together", play)
	Menu.column([solo, pair, Menu.option(box, "BackBtn", "Back", _close_sub_panel)])


func _start_deluxe_checkpoint(together: bool) -> void:
	GameData.resume_campaign_checkpoint(together)
	if GameData.campaign_checkpoint.get("on_road", false):
		_start_campaign_rally()
	else:
		_launch_deluxe()


func _launch_deluxe() -> void:
	var game := Deluxe.new()
	game.road_requested.connect(_start_campaign_rally)
	if GameData.endless_mode:
		game.return_to_menu.connect(_return_to_arcade)
	elif GameData.practice_mode:
		game.return_to_menu.connect(_return_to_practice.bind(GameData.stage_index))
	else:
		game.return_to_menu.connect(_show_menu)
	_start_scene(game)


func _start_campaign_rally() -> void:
	var race := Rally.new()
	race.campaign = true
	race.drivers = [0, 1] if GameData.coop_mode else [0]
	race.return_to_menu.connect(_show_menu)
	race.delivered.connect(_arrive_in_city)
	_start_scene(race)


func _arrive_in_city(reward: int) -> void:
	GameData.bananas += reward
	GameData.stage_index = 2
	_launch_deluxe()


func _start_scene(scene: Node2D) -> void:
	_typed_secret = ""
	_andrew_badge.visible = GameData.andrew_mode and scene.get_script() == Deluxe
	_andrew_overlay.hide()
	Juice.reset()
	if is_instance_valid(_active_scene):
		_active_scene.queue_free()
	_menu_layer.hide()
	_crt_rect.show()
	SeatInput.clear_all_states()
	_active_scene = scene
	add_child(scene)


func _start_museum() -> void:
	var museum := Museum.new()
	museum.exit_museum.connect(_return_from_original)
	_start_scene(museum)


func _return_from_original() -> void:
	_show_menu()
	_titles.get_node("MuseumStartBtn").grab_focus()


func _start_special_delivery(is_coop: bool, trial := 0) -> void:
	var delivery := preload("res://scripts/modes/special_delivery.gd").new()
	delivery.coop_mode = is_coop
	delivery.trial = trial
	delivery.return_to_menu.connect(_return_to_arcade)
	_start_scene(delivery)


func _start_tree_cup(versus: bool, decorative := false) -> void:
	var cup := preload("res://scripts/modes/tree_cup.gd").new()
	cup.coop_mode = versus
	cup.decorative_trees = decorative
	cup.return_to_menu.connect(_return_to_arcade)
	_start_scene(cup)


func _time_trial(benchmark: bool) -> void:
	var trial := preload("res://scripts/modes/reentry.gd")
	var auto := preload("res://scripts/modes/benchmark.gd")
	var race := auto.new() if benchmark else trial.new()
	race.return_to_menu.connect(_return_to_arcade)
	_start_scene(race)


func _return_to_arcade() -> void:
	_show_menu()
	_modes_btn.grab_focus()
	_open_arcade(_arcade_focus)


func _open_panel() -> void:
	for child in _sub_panel.get_children():
		_sub_panel.remove_child(child)
		child.queue_free()
	_home.hide()
	_sub_panel.show()
	_update_hint_strip(GameData.using_gamepad)
	_back_action = _show_home.bind(_title_focus)


func _close_sub_panel() -> void:
	_back_action.call()


func _page(heading: String, width := 500) -> VBoxContainer:
	_open_panel()
	var box := VBoxContainer.new()
	box.position = Vector2((960 - width) / 2.0, 14)
	box.size = Vector2(width, 464)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	_sub_panel.add_child(box)
	var title := Menu.label(box, heading.to_upper(), 28, Menu.GOLD)
	title.add_theme_font_override("font", Menu.lettering())
	return box


func _choose_coop_seat(start: Callable) -> void:
	var p1 := SeatInput.get_seat_device(0)
	var p2 := SeatInput.get_seat_device(1)
	if (p1 < 0) == (p2 < 0):
		start.call()
		return
	var box := _page("Who has the controller?")
	if _title_focus == _modes_btn:
		_back_action = _open_arcade.bind(_arcade_focus)
	elif _title_focus == _continue_btn:
		_back_action = _resume_options
	elif GameData.has_resumable_checkpoint():
		_back_action = _new_campaign.bind(true)
	Menu.label(box, "Both players can also use the shared keyboard.", 16)
	var choices := []
	for seat in 2:
		var b := Menu.option(
			box, "PadSeat%d" % seat, "Player %d" % [seat + 1], _launch_coop.bind(start, seat)
		)
		Menu.detail(
			b, "P2 uses J / L, I, O, U" if seat == 0 else "P1 uses A / D, Space, Shift, mouse"
		)
		choices.append(b)
	choices.append(Menu.option(box, "SeatBackBtn", "Back", _close_sub_panel))
	Menu.column(choices)


func _launch_coop(start: Callable, seat: int) -> void:
	# Re-read devices in case a pad was connected or unplugged at this prompt.
	var p1 := SeatInput.get_seat_device(0)
	var p2 := SeatInput.get_seat_device(1)
	if (p1 < 0) != (p2 < 0):
		SeatInput.assign_seat_device(seat, maxi(p1, p2), true)
	start.call()


func _open_arcade(target := "DeliverySoloBtn") -> void:
	_open_panel()
	_make_poster(_sub_panel, preload("res://assets/arcade/special_delivery.png"))
	var preview := Preview.new()
	_sub_panel.add_child(preview)
	var caption := _caption_under(_sub_panel)
	var list := _options_beside(_sub_panel)
	list.name = "Arcade"
	_update_hint_strip(GameData.using_gamepad)
	list.add_theme_constant_override("separation", 5)
	var heading := Menu.label(list, "ARCADE", 30, Menu.GOLD)
	heading.add_theme_font_override("font", Menu.lettering())
	var rows := []
	for game in [
		[
			"Special Delivery",
			[
				"DeliverySoloBtn",
				"Solo",
				_start_special_delivery.bind(false),
				"Deliver three boxes. Shoot the crowned banana to start the belt."
			],
			[
				"DeliveryCoopBtn",
				"Co-op",
				_choose_coop_seat.bind(_start_special_delivery.bind(true)),
				"Share three deliveries. One rider can power the belt for the other."
			]
		],
		[
			"The Last Tree Cup",
			[
				"TreeCupSoloBtn",
				"Solo targets",
				_start_tree_cup.bind(false),
				"Serve with Right Arrow or RT. Land a shot on each of the three stripes."
			],
			[
				"TreeCupVersusBtn",
				"Versus",
				_choose_coop_seat.bind(_start_tree_cup.bind(true)),
				"Each point plants a springy tree across the net. First to three wins."
			]
		],
		[
			"Endless Horde",
			[
				"EndlessBtn",
				"Solo",
				_start_deluxe.bind(3, true),
				"Hold the factory floor for as long as you can."
			],
			[
				"EndlessCoopBtn",
				"Co-op",
				_choose_coop_seat.bind(_start_deluxe.bind(3, true, true)),
				"Two riders, one factory floor. See how long you can hold it together."
			]
		],
		[
			"Canopy Rally",
			[
				"RaceSoloBtn",
				"1P race",
				_open_routes.bind(false),
				"Pick a courier or ape. Race five rivals on three roads across Simia-9."
			],
			[
				"RaceVersusBtn",
				"2P race",
				_open_routes.bind(true),
				"Two drivers on split screen. Four rivals. One express delivery."
			]
		],
		[
			"",
			[
				"ReentryBtn",
				"Time trial",
				_time_trial.bind(false),
				"Race 1,800 metres in under 42 seconds. Steer through rings and hop the crates."
			],
			[
				"BenchmarkBtn",
				"Benchmark",
				_time_trial.bind(true),
				"Frodo drives for 31 seconds with VSync off. See your FPS and frame times."
			]
		],
		[
			"",
			[
				"LookoutBtn",
				"Lookout 3D",
				Field.lookout.bind(self),
				"Turn the globe, collect 3D souvenirs or play Freight Watch in your browser."
			],
			[
				"TrialsBtn",
				"Field trials",
				Field.trials.bind(self),
				"Chase the truck, compare delivery routes or listen to the crew's signals."
			]
		],
	]:
		var group := VBoxContainer.new()
		group.add_theme_constant_override("separation", 2)
		list.add_child(group)
		if game[0] != "":
			Menu.label(group, game[0], 19, Menu.NOTE)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		group.add_child(row)
		var pair := []
		for choice in game.slice(1):
			var b := Menu.option(row, choice[0], choice[1], choice[2])
			b.focus_entered.connect(_describe_arcade.bind(b, caption, choice[3]))
			b.focus_entered.connect(preview.set_visible.bind(rows.size() in [3, 4]))
			pair.append(b)
		rows.append(pair)
	var back := Menu.option(list, "ArcadeBackBtn", "Back", _close_sub_panel)
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.focus_entered.connect(caption.set_text.bind("Return to the title screen."))
	for i in rows.size():
		for side in 2:
			var b: Button = rows[i][side]
			b.focus_neighbor_left = rows[i][0].get_path()
			b.focus_neighbor_right = rows[i][1].get_path()
			b.focus_neighbor_top = back.get_path() if i == 0 else rows[i - 1][side].get_path()
			b.focus_neighbor_bottom = (
				back.get_path() if i == rows.size() - 1 else rows[i + 1][side].get_path()
			)
	back.focus_neighbor_top = rows.back()[0].get_path()
	back.focus_neighbor_bottom = rows.front()[0].get_path()
	list.find_child(target, true, false).grab_focus()


func _describe_arcade(button: Button, caption: Label, copy: String) -> void:
	_arcade_focus = button.name
	caption.text = copy


func _open_routes(together: bool, selected := 0) -> void:
	_open_panel()
	_back_action = _open_arcade.bind(_arcade_focus)
	var preview := Preview.new()
	_sub_panel.add_child(preview)
	_update_hint_strip(GameData.using_gamepad)
	preview.routes(
		_options_beside(_sub_panel),
		_caption_under(_sub_panel),
		_open_drivers.bind(together),
		_close_sub_panel,
		selected
	)


func _open_drivers(road: int, together: bool, first := -1) -> void:
	var title := "Choose a driver"
	if together:
		title = "Player %d   /   Choose a driver" % (2 if first >= 0 else 1)
	var box := _page(title, 684)
	_back_action = (
		_open_routes.bind(together, road) if first < 0 else _open_drivers.bind(road, together)
	)
	var chooser := preload("res://scripts/ui/driver_select.gd")
	chooser.populate(box, first, _pick_driver.bind(together, road, first), _close_sub_panel)


func _pick_driver(id: int, together: bool, road: int, first: int) -> void:
	if not together:
		_start_rally(road, [id])
	elif first < 0:
		_open_drivers(road, true, id)
	else:
		_choose_coop_seat(_start_rally.bind(road, [first, id]))


func _start_rally(road: int, drivers: Array) -> void:
	var race := Rally.new()
	race.drivers = drivers
	race.route = road
	race.return_to_menu.connect(_return_to_arcade)
	_start_scene(race)


func _open_stage_select(index := 0) -> void:
	var box := _page("Stage practice", 610)
	Menu.label(box, "Solo practice. Your campaign and records stay as they are.", 16)
	var buttons := []
	for st in GameData.STAGES:
		var i: int = st.index
		var btn := Menu.option(
			box, "StageSelectActBtn_%d" % i, "%s   %s" % [st.code, st.name], _practice.bind(i)
		)
		if (
			GameData.has_resumable_checkpoint()
			and not GameData.campaign_checkpoint.get("on_road", false)
			and i == GameData.campaign_checkpoint.stage_index
		):
			Menu.detail(btn, "Checkpoint")
		elif GameData.is_stage_cleared_persisted(i):
			Menu.detail(btn, "Cleared")
		elif i > 0 and GameData.is_stage_unlocked_persisted(i):
			Menu.detail(btn, "Unlocked")
		buttons.append(btn)
	var drill := Menu.option(box, "WheelieDrillBtn", "Wheelie Parry", _start_wheelie_drill)
	Menu.detail(drill, "5 s drill")
	buttons.append(drill)
	buttons.append(Menu.option(box, "StageSelectBackBtn", "Back", _close_sub_panel))
	Menu.column(buttons, buttons[index])


func _start_wheelie_drill() -> void:
	GameData.begin_practice(0)
	var drill := preload("res://scripts/modes/wheelie_drill.gd").new()
	drill.return_to_menu.connect(_return_to_practice.bind(GameData.STAGES.size()))
	_start_scene(drill)


func _practice(index: int) -> void:
	GameData.begin_practice(index)
	_launch_deluxe()


func _return_to_practice(index: int) -> void:
	_show_menu()
	_titles.get_node("StageSelectBtn").grab_focus()
	_open_stage_select(index)


func _open_settings() -> void:
	var box := _page("Settings")
	box.add_theme_constant_override("separation", 5)
	var choices := []
	for item in [
		["fullscreen", "Fullscreen"],
		["crt_enabled", "CRT in game"],
		["shake_intensity", "Screen shake"],
		["hitstop_enabled", "Freeze on impact"],
		["aim_assist", "Aim assist"],
		["rumble_enabled", "Controller vibration"],
		["stick_profile", "Stick dead zones"],
		["hit_flash", "Hit flashes"],
		["music_volume", "Music"],
		["sfx_volume", "Sound effects"],
		["audio_pack", "Sound style"],
	]:
		var key: String = item[0]
		var btn := Menu.option(box, key, item[1], _change_setting.bind(key), 16)
		if key in ["shake_intensity", "music_volume", "sfx_volume", "stick_profile"]:
			btn.gui_input.connect(_adjust_level.bind(key))
		Menu.detail(btn, _setting_text(key))
		choices.append(btn)
	choices.append(Menu.option(box, "SettingsBackBtn", "Back", _close_sub_panel))
	Menu.column(choices)


func _setting_text(key: String) -> String:
	match key:
		"fullscreen":
			return (
				"Off"
				if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED
				else "On"
			)
		"stick_profile":
			return ["Small", "Standard", "Large"][GameData.stick_profile]
		"audio_pack":
			if GameData.audio_pack == "classic_2000":
				return "Camp recordings"
			return "Deluxe" if AudioEngine.has_deluxe_pack() else "Classic + synth"
		"shake_intensity", "music_volume", "sfx_volume":
			return "%d%%" % roundi(GameData.get(key) * 100)
	return "On" if GameData.get(key) else "Off"


func _adjust_level(event: InputEvent, key: String) -> void:
	var step := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
	if step != 0:
		get_viewport().set_input_as_handled()
		_change_setting(key, step)


func _change_setting(key: String, step := 1) -> void:
	match key:
		"fullscreen":
			_toggle_fullscreen()
			return
		"stick_profile":
			GameData.stick_profile = posmod(GameData.stick_profile + step, 3)
		"audio_pack":
			GameData.audio_pack = "classic_2000" if GameData.audio_pack == "deluxe" else "deluxe"
		"shake_intensity":
			GameData.shake_intensity = posmod(roundi(GameData.shake_intensity * 2) + step, 3) / 2.0
		"music_volume", "sfx_volume":
			GameData.set(key, posmod(roundi(GameData.get(key) * 5) + step, 6) / 5.0)
		_:
			GameData.set(key, not GameData.get(key))
			if key == "rumble_enabled" and GameData.rumble_enabled:
				Juice.rumble(0.4, 0.5, 0.15)
	GameData.save_settings()
	_sub_panel.find_child(key, true, false).get_node("Detail").text = _setting_text(key)


func _open_controls(focus := 0) -> void:
	var box := _page("Controls", 786)
	box.add_theme_constant_override("separation", 3)
	var choices := []
	var scheme := GameData.controls
	for i in 3:
		var name_text: String = ["Player 1 keys", "Player 2 keys", "Controller buttons"][i]
		var button := Menu.option(box, "Layout%d" % i, name_text, _editor.open.bind(self, i), 16)
		var brief := scheme.pad(2) + "   Jump     " + scheme.pad(3) + "   Wheelie"
		if i < 2:
			brief = (
				"%s / %s   Move     %s   Jump     %s   Fire"
				% [scheme.key(0, i), scheme.key(1, i), scheme.key(2, i), scheme.key(5, i)]
			)
		Menu.detail(button, brief)
		choices.append(button)
	var motion := Menu.option(box, "MotionBtn", "Reduced motion", _motion, 16)
	Menu.detail(motion, "On" if scheme.reduced else "Off")
	choices.append(motion)
	var pad_diag := Menu.option(
		box, "PadDiagBtn", "Controller & deadzone tester", _open_pad_diagnostics, 16
	)
	Menu.detail(pad_diag, ["Small", "Standard", "Large"][clampi(GameData.stick_profile, 0, 2)])
	choices.append(pad_diag)
	var note_btn := Menu.option(
		box, "PlaytestNoteBtn", "Playtest note & feedback", _open_playtest_note, 16
	)
	Menu.detail(note_btn, "Offline / GitHub")
	choices.append(note_btn)
	Menu.label(box, "Fixed shortcuts", 16, Menu.GOLD)
	for line in [
		"Keys    /    W jumps. Esc pauses. Aim with the mouse or fire in a direction.",
		"Pad    /    Move with the left stick. Aim with the right. RT fires and LT dashes.",
		"Campaign    /    Select gear with 1 to 4, Q / E or the wheel. Y cycles forward.",
		"Rally    /    Jump to start. Brake into turns to drift. Wheelie uses an item.",
		"Original    /    A and D move. Space jumps. Arrows fire. P pauses. Esc exits.",
	]:
		Menu.label(box, line, 13)
	choices.append(Menu.option(box, "ControlsBackBtn", "Back", _close_sub_panel, 16))
	Menu.column(choices, choices[clampi(focus, 0, choices.size() - 1)])


func _pad_diag_hover_label() -> String:
	var p1 := "Tap" if bool(GameData.controls.toggle[0]) else "Hold"
	var p2 := "Tap" if bool(GameData.controls.toggle[1]) else "Hold"
	return "P1 %s / P2 %s" % [p1, p2]


func _open_pad_diagnostics() -> void:
	var box := _page("Controller & deadzone tester", 786)
	box.add_theme_constant_override("separation", 6)
	_back_action = _open_controls.bind(4)
	var diag := PadDiagnostics.new()
	diag.name = "PadDiagnosticsView"
	box.add_child(diag)
	var zone_btn := Menu.option(box, "PadDiagZoneBtn", "Cycle dead zone", _cycle_pad_diag_deadzone, 16)
	Menu.detail(zone_btn, _setting_text("stick_profile"))
	var hover_btn := Menu.option(box, "PadDiagHoverBtn", "Cycle hover mode", _cycle_pad_diag_hover, 16)
	Menu.detail(hover_btn, _pad_diag_hover_label())
	var back_btn := Menu.option(box, "PadDiagBackBtn", "Back", _open_controls.bind(4), 16)
	Menu.column([zone_btn, hover_btn, back_btn], zone_btn)


func _cycle_pad_diag_deadzone() -> void:
	GameData.stick_profile = posmod(GameData.stick_profile + 1, 3)
	GameData.save_settings()
	var btn := _sub_panel.find_child("PadDiagZoneBtn", true, false)
	if btn:
		btn.get_node("Detail").text = _setting_text("stick_profile")


func _cycle_pad_diag_hover() -> void:
	var mask := (1 if bool(GameData.controls.toggle[0]) else 0) | (2 if bool(GameData.controls.toggle[1]) else 0)
	mask = posmod(mask + 1, 4)
	GameData.controls.toggle[0] = (mask & 1) != 0
	GameData.controls.toggle[1] = (mask & 2) != 0
	GameData.controls.clear()
	GameData.save_settings()
	var btn := _sub_panel.find_child("PadDiagHoverBtn", true, false)
	if btn:
		btn.get_node("Detail").text = _pad_diag_hover_label()


func _open_playtest_note() -> void:
	var box := _page("Playtest note & feedback", 740)
	box.add_theme_constant_override("separation", 6)
	_back_action = _open_controls.bind(5)
	var info := PlaytestNote.session_summary()
	Menu.label(
		box,
		"Build %s   ·   %s   ·   %s   ·   Rank %s" % [
			str(info["version"]), str(info["mode"]), str(info["seats"]), str(info["rank"])
		],
		16,
		Menu.GOLD,
	)
	Menu.label(
		box,
		"Opening a prefilled form sends the note to GitHub in the URL. Only Submit posts it publicly.",
		14,
	)
	var choices := []
	if not OS.has_feature("web"):
		var save_btn := Menu.option(box, "SaveNoteBtn", "Save offline note", _save_playtest_note, 16)
		Menu.detail(save_btn, "Markdown file")
		choices.append(save_btn)
	var copy_btn := Menu.option(box, "CopyNoteBtn", "Copy note to clipboard", _copy_playtest_note, 16)
	Menu.detail(copy_btn, "Ready to paste")
	choices.append(copy_btn)
	if not OS.has_feature("web"):
		var open_dir_btn := Menu.option(
			box, "OpenNotesDirBtn", "Open notes folder", _open_playtest_notes_folder, 16
		)
		Menu.detail(open_dir_btn, "Local folder")
		choices.append(open_dir_btn)
	var blank_btn := Menu.option(
		box, "BlankFeedbackBtn", "Open blank GitHub form", _open_feedback_form.bind(false), 16
	)
	Menu.detail(blank_btn, "No session data")
	choices.append(blank_btn)
	var send_btn := Menu.option(
		box, "SendFeedbackBtn", "Send note to GitHub", _open_feedback_form.bind(true), 16
	)
	Menu.detail(send_btn, "Prefill the form")
	choices.append(send_btn)
	var back_btn := Menu.option(box, "NoteBackBtn", "Back", _open_controls.bind(5), 16)
	choices.append(back_btn)
	Menu.column(choices, choices[0])


func _save_playtest_note() -> void:
	var res := PlaytestNote.export_to_path(PlaytestNote.default_export_path())
	var btn := _sub_panel.find_child("SaveNoteBtn", true, false)
	if btn:
		btn.get_node("Detail").text = (
			"Saved %s" % str(res.get("filename", "note.md"))
			if bool(res.get("ok", false))
			else "Export blocked"
		)


func _copy_playtest_note() -> void:
	DisplayServer.clipboard_set(PlaytestNote.build_markdown())
	var btn := _sub_panel.find_child("CopyNoteBtn", true, false)
	if btn:
		btn.get_node("Detail").text = "Copied Markdown"


func _open_playtest_notes_folder() -> void:
	var ok := PlaytestNote.open_notes_folder()
	var btn := _sub_panel.find_child("OpenNotesDirBtn", true, false)
	if btn:
		btn.get_node("Detail").text = "Opened folder" if ok else "Could not open"


func _open_feedback_form(share_note: bool) -> void:
	var url := PlaytestNote.build_issue_url() if share_note else PlaytestNote.blank_issue_url()
	var ok := OS.shell_open(url) == OK
	var btn := _sub_panel.find_child("SendFeedbackBtn" if share_note else "BlankFeedbackBtn", true, false)
	if btn:
		btn.get_node("Detail").text = "Opened browser" if ok else "Copy note instead"


func _motion() -> void:
	GameData.controls.reduced = not GameData.controls.reduced
	GameData.save_settings()
	_open_controls(3)


func _open_credits_controls() -> void:
	var box := _page("DigiPen Summer Camp   /   July 2000", 838)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for path in ["res://assets/bg/controls.png", "res://assets/bg/credits.png"]:
		var img := TextureRect.new()
		img.texture = load(path)
		img.custom_minimum_size = Vector2(410, 310)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(img)
	Menu.column([Menu.option(box, "CreditsBackBtn", "Back", _close_sub_panel)])


func _on_andrew_mode() -> void:
	if _andrew_tween != null and is_instance_valid(_andrew_tween):
		_andrew_tween.kill()
		_andrew_tween = null
	AudioEngine.play_synth("unlock", 0.9, 1.05, 0.0)
	Juice.add_shake(0.6)
	_andrew_badge.visible = true
	_andrew_overlay.visible = true
	_andrew_overlay.modulate.a = 1.0
	_andrew_tween = create_tween()
	_andrew_tween.tween_interval(1.4)
	_andrew_tween.tween_property(_andrew_overlay, "modulate:a", 0.0, 0.6)
	_andrew_tween.tween_callback(func() -> void: _andrew_overlay.visible = false)
