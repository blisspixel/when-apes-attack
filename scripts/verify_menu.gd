extends SceneTree

## Exercise the real menu with a disposable profile. Use fixtures only for the
## end of a practice act, save interruption, and known frame intervals.
var _main: Node
var _data: Node
var _path: String
var _failed := false


func _initialize() -> void:
	_run.call_deferred()
	create_timer(320, true, false, true).timeout.connect(func(): quit(2))


func _check(ok: bool, message: String) -> void:
	print("[MENU] ", "PASS " if ok else "FAIL ", message)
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
	for i in 11:
		if _focused(id):
			await _press([KEY_ENTER])
			return
		await _press([KEY_DOWN])
	_check(false, id + " reachable")


func _practice() -> void:
	_data.grant_weapon("shotgun", 4)
	_data.owned_upgrades.twin_jet = true
	var before: Dictionary = _data.snapshot_modern_campaign_progress()
	await _choose("StageSelectBtn")
	await _choose("StageSelectActBtn_5")
	_check(
		_data.practice_mode and _data.stage_index == 5, "All six acts available on a fresh profile"
	)
	_data.add_kill()
	_data.add_score(1000)
	_data.discover_lore("lore_jungle")
	_main._active_scene._on_boss_defeated(Vector2.ZERO)
	await process_frame
	_check(_focused("GameOverTryBtn"), "Practice clear offers a retry without a shop or credits")
	await _press([KEY_ENTER])
	_check(
		_data.score == 0 and _data.practice_mode and not paused,
		"Practice retry starts a clean attempt"
	)
	await _press([KEY_ESCAPE, KEY_RIGHT, KEY_RIGHT, KEY_ENTER])
	_check(
		_focused("StageSelectActBtn_5") and not _data.practice_mode,
		"Pause returns to the selected act"
	)
	_check(
		_data.snapshot_modern_campaign_progress() == before and _data.weapons.shotgun.ammo == 4,
		"Restored live inventory including ammo"
	)
	_check(
		(
			_data.high_score == 0
			and _data.best_combo == 0
			and _data.discovered_lore.is_empty()
			and not FileAccess.file_exists(_path)
		),
		"Practice created no records or save"
	)
	await _press([KEY_ESCAPE])
	_check(_focused("StageSelectBtn"), "Back from practice restores title focus")


func _benchmark() -> void:
	var before: Dictionary = _data.snapshot_modern_campaign_progress()
	var sync := DisplayServer.window_get_vsync_mode()
	await _choose("ModeSelectBtn")
	await _press([KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_RIGHT])
	_check(_focused("BenchmarkBtn"), "Benchmark beside time trial")
	await _press([KEY_ENTER])
	var race: Node = _main._active_scene
	if not race or not race.has_method("summarize"):
		_check(false, "Benchmark launched")
		return
	_check(race.warming_up and race._frames.is_empty(), "Warmup excluded")
	var intervals := PackedInt64Array([30000, 20000])
	for i in 98:
		intervals.append(10000)
	var stats: Dictionary = race.summarize(intervals)
	_check(
		(
			stats.frames == 100
			and stats.late == 2
			and stats.p99_ms == 20.0
			and is_equal_approx(stats.fps, 100.0 / 1.03)
		),
		"Average rate, 60 Hz budget and nearest-rank P99"
	)
	_check(race.summarize(PackedInt64Array()).is_empty(), "Empty sample handled")
	for i in 2400:
		if _focused("RetryBtn"):
			break
		await physics_frame
	_check(
		(
			_focused("RetryBtn")
			and race.distance == 1800
			and race.rings == 19
			and race.crashes == 0
			and absf(race.clock - 31.38) < 0.02
		),
		"Automatic 19-ring drive"
	)
	_check(DisplayServer.window_get_vsync_mode() == sync, "Display restored at finish")
	await _press([KEY_ENTER])
	_check(race.warming_up and race.report.is_empty() and race.rings == 0, "Rerun resets counters")
	await _press([KEY_ESCAPE])
	_check(
		_focused("BenchmarkBtn") and DisplayServer.window_get_vsync_mode() == sync,
		"Cancel restores display and Arcade selection"
	)
	await _press([KEY_ESCAPE])
	_check(
		(
			_focused("ModeSelectBtn")
			and _data.snapshot_modern_campaign_progress() == before
			and not FileAccess.file_exists(_path)
		),
		"Back to title without a save"
	)


func _pointer() -> void:
	var target: Button = _main._titles.get_node("MuseumStartBtn")
	var motion := InputEventMouseMotion.new()
	motion.position = target.get_global_rect().get_center()
	motion.relative = Vector2(5, 3)
	root.push_input(motion, true)
	await process_frame
	_check(
		_focused("MuseumStartBtn") and _main._poster.texture == load("res://assets/bg/title.png"),
		"Pointer selects the camp poster"
	)
	await _press([KEY_UP])
	_check(
		(
			_focused("ModeSelectBtn")
			and _main._poster.texture == load("res://assets/arcade/cover.png")
		),
		"Keyboard takes focus from parked pointer"
	)
	await _press([KEY_ENTER, KEY_ENTER, KEY_P])
	_check(_focused("ResumeBtn"), "Keyboard opens Arcade pause")
	var leave: Button = _main._active_scene.find_child("ArcadeBtn", true, false)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = leave.get_global_rect().get_center()
		root.push_input(click, true)
		await process_frame
	_check(_focused("DeliverySoloBtn"), "Mouse returns to the same Arcade option")
	await _press([KEY_ESCAPE])


func _options() -> void:
	for id in ["ControlsBtn", "CreditsBtn"]:
		await _choose(id)
		_check(_main._sub_panel.visible, id + " opens")
		await _press([KEY_ESCAPE])
		_check(_focused(id), id + " restored")
	await _choose("SettingsBtn")
	for id in [
		"crt_enabled",
		"shake_intensity",
		"hitstop_enabled",
		"aim_assist",
		"rumble_enabled",
		"music_volume",
		"sfx_volume",
		"audio_pack"
	]:
		var old = _data.get(id)
		await _press([KEY_DOWN, KEY_ENTER])
		_check(_focused(id) and _data.get(id) != old, "Change and retain focus on " + id)
		if id == "music_volume":
			await _press([KEY_LEFT])
			_check(is_equal_approx(_data.music_volume, old), "Left reduces volume")
			await _press([KEY_RIGHT])
	await _press([KEY_DOWN, KEY_ENTER])
	var save: Dictionary = _data.parse_save_from_path(_path)
	_check(
		(
			_focused("SettingsBtn")
			and save.campaign_checkpoint.is_empty()
			and save.music_volume == 1.0
			and save.sfx_volume == 0
			and not save.crt_enabled
		),
		"Settings persist without a campaign"
	)


func _checkpoint() -> void:
	_data.mark_stage_cleared(0)
	_data.reset_run(1)
	_data.score = 2300
	_data.save_campaign_checkpoint()
	_main._show_menu()
	await process_frame
	_check(_focused("ContinueCampaignBtn"), "Continue highlighted")
	var digest := FileAccess.get_sha256(_path)
	for id in ["CampaignStartBtn", "CoopStartBtn"]:
		await _choose(id)
		_check(_focused("KeepBtn"), id + " defaults to keeping Continue")
		await _press([KEY_DOWN, KEY_ESCAPE])
		_check(_focused(id) and FileAccess.get_sha256(_path) == digest, "Cancel " + id)
		await _press([KEY_ENTER, KEY_ENTER])
		_check(
			_focused(id) and FileAccess.get_sha256(_path) == digest, "Keep checkpoint from " + id
		)
	# Block the temporary file, then model interruption between the two renames.
	var temp := _path + ".tmp"
	if DirAccess.make_dir_absolute(temp) != OK:
		_check(false, "Failed-write fixture")
		return
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "crt_enabled", true)
	_check(
		not _data._replace_save(cfg) and FileAccess.get_sha256(_path) == digest,
		"Failed write keeps save"
	)
	DirAccess.remove_absolute(temp)
	DirAccess.rename_absolute(_path, _path + ".bak")
	_data.campaign_checkpoint = {}
	_data._load_save()
	_check(
		_data.has_resumable_checkpoint() and _data.campaign_checkpoint.score == 2300,
		"Interrupted replacement reopens the last checkpoint"
	)
	_data.save_settings()
	_check(FileAccess.get_sha256(_path) == digest, "Settings rewrite retains recovered campaign")
	await _choose("CampaignStartBtn")
	await _press([KEY_DOWN, KEY_ENTER])
	_check(
		_main._active_scene != null and not _data.has_resumable_checkpoint(), "Confirmed new run"
	)
	_main._show_menu()
	await process_frame


func _road() -> void:
	var game := _main._active_scene as Node
	game._complete_stage()
	await process_frame
	await _press([KEY_ENTER])
	await process_frame


func _story_rally() -> void:
	_main._start_deluxe(1, false, true)
	await process_frame
	_data.score = 7710
	_data.bananas = 61
	await _road()
	var race: Node = _main._active_scene
	if not race or not race.has_method("place"):
		_check(false, "Road after forest shop")
		return
	_check(race.campaign and race.drivers == [0, 1] and not paused, "Co-op campaign grid")
	_check(
		_data.parse_save_from_path(_path).campaign_checkpoint.get("on_road", false), "Road saved"
	)
	await _press([KEY_ESCAPE, KEY_LEFT, KEY_ENTER])
	_check(_focused("ContinueCampaignBtn"), "Title from road pause")
	_data._load_save()
	await _press([KEY_ENTER])
	race = _main._active_scene
	if not race or not race.has_method("place"):
		_check(false, "Continue goes to road")
		return
	_check(race.drivers == [0] and _data.score == 7710, "Solo Continue at road")
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_SPACE
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await physics_frame
		await physics_frame
	for i in 85 * 60:
		if _focused("ArcadeBtn"):
			break
		await physics_frame
	_check(
		_focused("ArcadeBtn") and race.racers[0].finish_time > 0, "Act 3 offered after finishing"
	)
	for tick in 900:
		if race.racers.all(func(driver): return driver.finish_time > 0):
			break
		await physics_frame
	_check(
		race.racers.all(func(driver): return driver.finish_time > 0), "All six finish times settle"
	)
	var reward: int = race.reward
	await _press([KEY_ENTER])
	var cp: Dictionary = _data.parse_save_from_path(_path).campaign_checkpoint
	_check(cp.stage_index == 2 and not cp.has("on_road"), "Arrival saves the city")
	_check(cp.score == 7710 and cp.bananas == 61 + reward, "One reward, score preserved")
	_main._show_menu()
	await process_frame


func _solo_rally() -> void:
	await _choose("ModeSelectBtn")
	await _choose("RaceSoloBtn")
	await _press([KEY_DOWN, KEY_ENTER])
	_check(_focused("Driver0"), "Market driver grid")
	await _press([KEY_ESCAPE])
	_check(_focused("Road1"), "Back restores route")
	await _press([KEY_DOWN, KEY_ENTER, KEY_RIGHT, KEY_RIGHT, KEY_ENTER])
	var race: Node = _main._active_scene
	if not race or not race.has_method("place"):
		_check(false, "Select a solo race")
		return
	_check(race.drivers == [2] and race.route == 2, "Pip on the night shift")
	var a = race.racers[0]
	var b = race.racers[2]
	# Exercise item counters in isolation before the full two-player road run.
	a.item = a.Item.COCONUT
	b.item = b.Item.SHIELD
	a.use_item(race.racers)
	b.use_item(race.racers)
	_check(b.incoming > 0 and b.shield > 0, "Aim at nearest opponent")
	for i in 50:
		b.drive(1.0 / 60, race.course, [b], 0, false, false, false)
	_check(b.shield == 0 and b.impact == 0, "Shield stops one coconut")
	a.item = a.Item.BATTERY
	a.use_item(race.racers)
	_check(a.boost > 0 and not a.item, "Battery consumed")
	for i in 48:
		a.drive(1.0 / 60, race.course, [a], 1, false, true, false)
	a.drive(1.0 / 60, race.course, [a], 1, false, false, false)
	_check(a.notice == "Drift boost!", "Release drift on a bend")
	await _press([KEY_ESCAPE, KEY_LEFT, KEY_ENTER])
	_check(
		_focused("RaceSoloBtn") and not FileAccess.file_exists(_path), "Solo race leaves no save"
	)
	await _press([KEY_ESCAPE])


func _run() -> void:
	_data = root.get_node("GameData")
	_path = ProjectSettings.globalize_path(_data.save_path)
	if (
		_data.is_player_save()
		or FileAccess.file_exists(_path)
		or FileAccess.file_exists(_path + ".bak")
	):
		printerr("[MENU] Supply a new scratch --save-path")
		quit(2)
		return
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	await process_frame
	_check(_focused("CampaignStartBtn"), "Fresh title focuses Campaign")
	await _practice()
	await _solo_rally()
	await _benchmark()
	await _pointer()
	await _options()
	await _checkpoint()
	await _story_rally()
	if not _failed:
		print("[MENU] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
