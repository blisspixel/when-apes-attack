extends SceneTree

## Verify Power Steal room (Trial.STEAL), Bomber telegraph, Cyber flank, and cutscene isolation (0.11.0).

var _data: Node
var _main: Node
var _world: Node2D
var _failed := false
var _held := {}


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("[STEAL] Timed out")
		quit(2)
	)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("[STEAL] ", "PASS " if ok else "FAIL ", label)
	_failed = _failed or not ok


func _key(code: Key, down: bool) -> void:
	if _held.get(code, false) == down:
		return
	held_set(code, down)


func held_set(code: Key, down: bool) -> void:
	_held[code] = down
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	await physics_frame
	_key(code, false)
	for _i in 3:
		await physics_frame


func _focus_option(target_name: String, max_steps := 14) -> bool:
	for _i in max_steps:
		var f := root.gui_get_focus_owner()
		if f and f.name == target_name:
			return true
		await _tap(KEY_DOWN)
	var final_f := root.gui_get_focus_owner()
	return final_f != null and final_f.name == target_name


func _test_power_steal() -> void:
	_main._modes_btn.grab_focus()
	_main._open_arcade("TrialsBtn")
	await _tap(KEY_ENTER)
	if not await _focus_option("BayBtn", 14):
		_check(false, "Reach BayBtn")
		return
	await _tap(KEY_ENTER)
	if not await _focus_option("BayStealPair", 8):
		_check(false, "Reach BayStealPair")
		return
	await _tap(KEY_ENTER)
	for _i in 4:
		await process_frame

	var room: Node = _main._active_scene
	if not room:
		_check(false, "Launch Power Steal co-op")
		return
	_check(
		room.trial == room.Trial.STEAL
		and room.powered
		and not room.lift_powered
		and room._belt_active()
		and room._lift != null
		and room.riders.size() == 2,
		"Power Steal starts with belt active and dispatch lift ready"
	)

	var p1: CharacterBody2D = room.riders[0]
	p1.position = Vector2(380.0, room.DECK - 33.0)
	p1.velocity = Vector2.ZERO
	for _i in 4:
		await physics_frame
	var v_before: float = p1.velocity.x
	_check(float(room._belt_grace[0]) > 0.05 and v_before > 40.0, "Belt charges P1 launch grace")

	room._power_belt(1)
	_check(
		room.lift_powered and not room._belt_active() and room.steals == 1,
		"Stealing power activates lift and cuts overhead belt"
	)
	await physics_frame
	await physics_frame
	_check(p1.velocity.x > v_before, "120 ms belt grace carries P1 forward when belt cuts")

	for _i in 60:
		await physics_frame
	_check(room.lift_y < room.LIFT_LOW_Y - 120.0, "Powered dispatch lift climbs toward deck")

	room._power_belt(0)
	_check(not room.lift_powered and room._belt_active() and room.steals == 2, "Second charge returns power to belt")

	await _tap(KEY_ESCAPE)
	await _tap(KEY_LEFT)
	await _tap(KEY_ENTER)
	for _i in 3:
		await process_frame


func _build_floor_world() -> void:
	if _world:
		_world.free()
	_data.reset_run(0, false, false)
	_world = Node2D.new()
	root.add_child(_world)
	var floor_body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1280, 80)
	col.shape = rect
	floor_body.position = Vector2(640, 460)
	floor_body.add_child(col)
	_world.add_child(floor_body)


func _test_enemy_tells() -> void:
	_build_floor_world()
	var p: CharacterBody2D = load("res://scripts/entities/player.gd").new()
	p.player_id = 0
	p.position = Vector2(200, 387)
	_world.add_child(p)

	var bomber: CharacterBody2D = load("res://scripts/entities/enemy_monkey.gd").new()
	bomber.kind = "bomber"
	bomber.position = Vector2(520, 387)
	_world.add_child(bomber)
	await physics_frame
	bomber._attack_timer = 0.01
	await physics_frame
	await physics_frame
	_check(
		float(bomber._windup_timer) > 0.2 and get_nodes_in_group("enemy_bananas").is_empty(),
		"Bomber enters visible windup before throwing banana"
	)
	for _i in 32:
		await physics_frame
	_check(get_nodes_in_group("enemy_bananas").size() >= 1, "Bomber throws banana after windup completes")

	var cyber: CharacterBody2D = load("res://scripts/entities/enemy_monkey.gd").new()
	cyber.kind = "cyber"
	cyber.position = Vector2(660, 387)
	_world.add_child(cyber)
	await physics_frame
	cyber.facing_right = false
	cyber.hp = 68.0
	cyber.take_damage(16.0, Vector2.RIGHT * 130.0, "pistol")
	_check(is_equal_approx(float(cyber.hp), 52.0), "Cyber Ape takes standard damage from front")
	cyber.take_damage(16.0, Vector2.LEFT * 130.0, "pistol")
	_check(is_equal_approx(float(cyber.hp), 30.4), "Cyber Ape rear plug takes 1.35x flank bonus")

	_world.free()
	_world = null


func _test_cutscene_isolation() -> void:
	var cut: CanvasLayer = load("res://scripts/ui/cutscene_overlay.gd").new()
	_main.add_child(cut)
	_data.set_using_gamepad(false)
	cut.play_cutscene("intro_crash")
	_check(cut._hint_lbl.text.contains("SPACE"), "Cutscene shows keyboard prompt when using keyboard")
	_data.set_using_gamepad(true)
	cut._show_panel()
	_check(cut._hint_lbl.text.contains("[A]"), "Cutscene shows gamepad prompt when using controller")

	var seats := root.get_node("SeatInput")
	seats.gameplay_active = true
	seats.assign_seat_device(0, 4, true)
	for pressed in [true, false]:
		var wrong := InputEventJoypadButton.new()
		wrong.device = 9
		wrong.button_index = JOY_BUTTON_B
		wrong.pressed = pressed
		Input.parse_input_event(wrong)
		Input.flush_buffered_events()
	_check(cut.is_active(), "Unassigned controller cannot skip cutscene")

	for pressed in [true, false]:
		var right := InputEventJoypadButton.new()
		right.device = 4
		right.button_index = JOY_BUTTON_B
		right.pressed = pressed
		Input.parse_input_event(right)
		Input.flush_buffered_events()
	_check(not cut.is_active(), "Assigned P1 controller skips cutscene")
	seats.unassign_seat(0)
	seats.gameplay_active = false
	_data.set_using_gamepad(false)
	paused = false
	cut.queue_free()
	await process_frame


func _run() -> void:
	_data = root.get_node("GameData")
	if _data.is_player_save() or FileAccess.file_exists(_data.save_path):
		printerr("[STEAL] Supply a scratch --save-path")
		quit(2)
		return
	var before: Dictionary = _data.snapshot_modern_campaign_progress()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	await _test_power_steal()
	_check(
		before == _data.snapshot_modern_campaign_progress()
		and not FileAccess.file_exists(_data.save_path),
		"Power Steal leaves campaign progress and save untouched"
	)
	await _test_enemy_tells()
	await _test_cutscene_isolation()

	_main.free()
	if not _failed:
		print("[STEAL] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
