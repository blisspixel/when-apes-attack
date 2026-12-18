extends SceneTree

# Identical output from v0.4.0 and v0.5.0 with the same Act 2 checkpoint.
const LEGACY := """[stats]

high_score=0
best_combo=0
discovered_lore=[]

[settings]

crt_enabled=true
shake_intensity=1.0
hitstop_enabled=true
rumble_enabled=true
aim_assist=true
audio_pack="deluxe"
sfx_volume=1.0
music_volume=0.8

[campaign]

highest_unlocked_stage=1
cleared_stages=Array[int]([])

[campaign_checkpoint]

stage_index=1
stage_code="ACT 2"
stage_name="THE DEEP ALIEN FOREST"
score=7850
bananas=58
lives=2
total_kills=33
unlocked_weapons=Array[String](["pistol", "shotgun"])
upgrades=Array[String](["twin_jet"])
"""

var _main: Node
var _data: Node
var _path: String
var _failed := false


func _initialize() -> void:
	_run.call_deferred()
	create_timer(320, true, false, true).timeout.connect(func(): quit(2))


func _check(ok: bool, message: String) -> void:
	print("[ACCESS] ", "PASS " if ok else "FAIL ", message)
	_failed = _failed or not ok


func _press(keys: Array) -> void:
	for code in keys:
		for down in [true, false]:
			var event := InputEventKey.new()
			event.keycode = code
			event.pressed = down
			root.push_input(event)
			await process_frame
		await process_frame


func _focused(id: String) -> bool:
	var focus := root.gui_get_focus_owner()
	return focus != null and focus.name == id and focus.is_visible_in_tree()


func _choose(id: String) -> void:
	for i in 14:
		if _focused(id):
			await _press([KEY_ENTER])
			return
		await _press([KEY_DOWN])
	_check(false, id + " reachable")


func _store(copy: String) -> void:
	var f := FileAccess.open(_path, FileAccess.WRITE)
	f.store_string(copy)
	f.close()


func _legacy() -> void:
	_store(LEGACY)
	_data._load_save()
	var cp: Dictionary = _data.campaign_checkpoint
	_check(
		(
			_data.last_save_load_status == "ok"
			and cp.get("stage_index") == 1
			and cp.get("score") == 7850
			and cp.get("lives") == 2
			and cp.get("bananas") == 58
			and cp.get("total_kills") == 33
		),
		"Act 2 from v0.4 and v0.5"
	)
	_check(
		cp.get("unlocked_weapons") == ["pistol", "shotgun"] and cp.get("upgrades") == ["twin_jet"],
		"Retain gear"
	)
	_check(FileAccess.get_file_as_string(_path) == LEGACY, "No rewrite on read")
	_data.save_settings()
	_check(
		FileAccess.get_file_as_string(_path + ".bak") == LEGACY,
		"First settings edit keeps original"
	)
	var migrated := FileAccess.get_file_as_string(_path)
	_store(migrated.get_slice("[footer]", 0))
	_check(
		_data.parse_save_from_path(_path).status == "corrupt_incomplete",
		"Reject truncation on a valid field boundary"
	)
	_data.campaign_checkpoint = {}
	_data._load_save()
	_check(_data.campaign_checkpoint == cp, "Recover original after an incomplete migration")
	var future := migrated.replace("version=1", "version=2")
	_store(future)
	_data._load_save()
	_data.save_settings()
	_check(
		(
			_data.last_save_load_status == "unsupported_format"
			and FileAccess.get_file_as_string(_path) == future
			and FileAccess.get_file_as_string(_path + ".bak") == LEGACY
		),
		"Leave future save and its backup intact"
	)
	var unknown := future + "\n[new_features]\nnew_field={42: 1}\n"
	_store(unknown)
	_data._load_save()
	_data.save_settings()
	_check(
		(
			_data.last_save_load_status == "unsupported_format"
			and FileAccess.get_file_as_string(_path) == unknown
		),
		"Check format before parsing unknown syntax"
	)
	_store(migrated)
	_data._load_save()
	_check(
		_data.campaign_checkpoint == cp and _data.controls.keys == _data.controls.KEYS,
		"Migrate to default controls with matching checkpoint"
	)


func _pad(code: int, down: bool) -> InputEventJoypadButton:
	var pad := InputEventJoypadButton.new()
	pad.device = 77
	pad.button_index = code
	pad.pressed = down
	return pad


func _tap_button(code: int) -> void:
	for down in [true, false]:
		root.push_input(_pad(code, down))
		await process_frame


func _gameplay() -> void:
	var seats := root.get_node("SeatInput")
	seats.register_gameplay_owner(_main)
	seats.assign_seat_device(0, 77, true)
	for down in [true, false]:
		seats._input(_pad(JOY_BUTTON_LEFT_SHOULDER, down))
		seats._input(_pad(JOY_BUTTON_RIGHT_STICK, down))
		_check(
			(
				seats.is_seat_jump_held(0) == down
				and seats.is_seat_dash_held(0) != down
				and seats.is_seat_fire_held(0) == down
			),
			"Mapped jump and fire %s" % down
		)
		seats._input(_pad(JOY_BUTTON_A, down))
		_check(seats.is_seat_dash_held(0) == down, "Swapped wheelie %s" % down)
	seats.unregister_gameplay_owner(_main)
	seats.unassign_seat(0)
	for down in [true, false]:
		for key in [KEY_F, KEY_V]:
			var input := InputEventKey.new()
			input.keycode = key
			input.physical_keycode = key
			input.pressed = down
			Input.parse_input_event(input)
		await physics_frame
		await process_frame
		_check(
			(
				Input.is_action_pressed("move_right") == down
				and Input.is_key_pressed(_data.controls.keys[7]) == down
			),
			"Custom keys simultaneously %s" % down
		)


func _layouts() -> void:
	var c = _data.controls
	await _choose("ControlsBtn")
	await _choose("Layout0")
	await _choose("Action1")
	await _press([KEY_Q])
	_check(_main._editor._waiting == 1 and c.key(1) == "D", "Reserve gear shortcut")
	await _press([KEY_ESCAPE])
	_check(_focused("Action1") and _main._editor._waiting < 0, "Cancel capture")
	await _press([KEY_ENTER, KEY_F])
	_check(c.key(1) == "F" and _focused("Action1"), "Set P1 right")
	await _choose("HoverMode")
	await _press([KEY_ESCAPE])
	_check(_focused("Layout0"), "Back to layout")
	await _choose("Layout1")
	await _choose("Action0")
	await _press([KEY_V, KEY_ESCAPE])
	_check(c.key(0, 1) == "V" and c.key(1) == "F", "Independent P2 mapping")
	await _choose("Layout2")
	await _choose("Action2")
	await _tap_button(JOY_BUTTON_LEFT_SHOULDER)
	_check(c.pad(2) == "LB" and c.pad(3) == "A", "Swap two controller buttons")
	await _press([KEY_ESCAPE])
	await _choose("MotionBtn")
	c.restore(ConfigFile.new())
	_data._load_save()
	_check(
		(
			c.reduced
			and c.pad(2) == "LB"
			and c.key(1) == "F"
			and c.key(0, 1) == "V"
			and c.toggle == [true, false]
			and _data.campaign_checkpoint.score == 7850
		),
		"Settings survive reload, checkpoint unchanged"
	)
	_check(
		(
			c.hover(0, true, true, true, false)
			and c.hover(0, false, false, false, false)
			and not c.hover(1, false, false, false, false)
		),
		"Release to keep hovering only for P1"
	)
	_check(
		(
			not c.hover(0, true, true, false, false)
			and c.hover(0, true, true, false, false)
			and not c.hover(0, false, false, true, false)
		),
		"Tap off or land to clear"
	)
	_check(
		c.hover(0, true, true, false, false) and not c.hover(0, false, false, false, true),
		"Brake or dry tank clears latch"
	)
	await _press([KEY_ESCAPE])
	await _gameplay()
	await _choose("ControlsBtn")
	for layout in ["Layout2", "Layout1"]:
		await _choose(layout)
		await _choose("Defaults")
		await _press([KEY_ESCAPE])
	_check(
		c.keys == c.KEYS and c.buttons == c.BUTTONS and c.toggle == [false, false],
		"Restore defaults"
	)
	await _choose("MotionBtn")
	await _press([KEY_ESCAPE])
	var bad := ConfigFile.new()
	var duplicate: Array = c.KEYS.duplicate()
	duplicate[1] = duplicate[0]
	bad.set_value("controls", "keys", duplicate)
	bad.set_value("controls", "buttons", [null])
	bad.set_value("controls", "hover_0", "yes")
	c.restore(bad)
	_check(
		c.keys == c.KEYS and c.buttons == c.BUTTONS and not c.toggle[0],
		"Ignore conflicting or malformed bindings"
	)


func _copy() -> void:
	_main._start_deluxe(1, false, true)
	await process_frame
	var hud: CanvasLayer = _main._active_scene._hud
	var sheet := Rect2(0, 0, 960, 540)
	var anchors := ["waterfall", "bend", "tooth", "Lou", "Turbo", "bench"]
	for i in 6:
		var stage: Dictionary = _data.STAGES[i]
		hud.show_stage_intro(stage)
		await process_frame
		await process_frame
		var lore: Label = hud._intro_lore
		_check(
			(
				sheet.encloses(hud._intro_title.get_global_rect())
				and sheet.encloses(lore.get_global_rect())
				and lore.get_line_count() <= 2
				and anchors[i] in lore.text
			),
			"Act %d landmark and intro fit at 960 x 540" % (i + 1)
		)


func _team() -> void:
	var game = _main._active_scene
	game._hud.hide_stage_intro()
	game._spawn_timer = 20.0
	var p = game._player
	var q = game._player2
	p.position.x = 240
	q.position.x = 1220
	var event := InputEventKey.new()
	event.keycode = KEY_L
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	for i in 38:
		await physics_frame
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	_check(
		absf(q.position.x - p.position.x - 1000) < 1 and game._hud._regroup.visible,
		"Both riders stay inside the shared view"
	)
	var left: Vector2 = p.get_global_transform_with_canvas().origin
	var right: Vector2 = q.get_global_transform_with_canvas().origin
	_check(left.x > 35 and right.x < 925, "Camera keeps both chairs on the canvas")
	p.velocity = Vector2.ZERO
	q.velocity = Vector2.ZERO
	var lives: int = _data.lives
	q.take_damage(500)
	for i in 15:
		await physics_frame
	_check(
		q.is_downed and q._revive_progress == 0 and _data.lives == lives,
		"Downed partner waits without charging a life"
	)
	p.position = q.position - Vector2(65, 0)
	for i in 35:
		await physics_frame
	_check(
		q._revive_progress > 0 and not game._hud._regroup.visible, "Closing the gap starts a revive"
	)
	p.position.x -= 210
	var previous: float = q._revive_progress
	for i in 15:
		await physics_frame
	_check(q._revive_progress < previous and q.is_downed, "Leaving slows the rescue")
	p.position = q.position - Vector2(65, 0)
	for i in 100:
		await physics_frame
	_check(
		(
			not q.is_downed
			and _data.p2_health == int(_data.max_health * 0.65)
			and _data.lives == lives
		),
		"Teammate revived at 65 percent without a shared life"
	)
	_data.bananas = 80
	game._complete_stage()
	await process_frame
	await process_frame
	var buy = game._hud._shop_cards.find_child("ShopBuyBtn_*", true, false)
	if not buy:
		_check(false, "Choose a team upgrade")
		return
	var item: String = str(buy.name).trim_prefix("ShopBuyBtn_")
	var cost := 0
	for upgrade in _data.UPGRADES:
		if upgrade.id == item:
			cost = upgrade.cost
	buy.grab_focus()
	await _press([KEY_ENTER])
	_check(
		(
			cost > 0
			and _data.has_upgrade(item)
			and _data.bananas == 80 - cost
			and _focused("ShopNextBtn")
		),
		"Shared shop charges once and restores focus"
	)


func _run() -> void:
	_data = root.get_node("GameData")
	_path = ProjectSettings.globalize_path(_data.save_path)
	if (
		_data.is_player_save()
		or FileAccess.file_exists(_path)
		or FileAccess.file_exists(_path + ".bak")
	):
		printerr("[ACCESS] Supply a new scratch --save-path")
		quit(2)
		return
	_legacy()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	await process_frame
	await _layouts()
	await _copy()
	await _team()
	if not _failed:
		print("[ACCESS] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
