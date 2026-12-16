extends SceneTree

## Fixed floor fixture. The Silverback throws its own salvo. Only ordinary
## input events drive the rider, deflection, dash and fallback victory.

var _world: Node2D
var _boss: CharacterBody2D
var _player: CharacterBody2D
var _data: Node
var _defeats := 0
var _stolen := false
var _failed := false


func _initialize() -> void:
	create_timer(20.0).timeout.connect(func() -> void:
		printerr("[SILVERBACK] Timed out")
		quit(2)
	)
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	print("[SILVERBACK] ", "PASS " if ok else "FAIL ", label)
	_failed = _failed or not ok
	return ok


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _set_up(coop := false) -> void:
	if _world:
		_world.free()
	_data.reset_run(0, false, coop)
	_defeats = 0
	_stolen = false
	_world = Node2D.new()
	root.add_child(_world)
	var floor_body := StaticBody2D.new()
	var collider := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(960, 80)
	collider.shape = rect
	floor_body.position = Vector2(480, 460)
	floor_body.add_child(collider)
	_world.add_child(floor_body)
	for seat in range(2 if coop else 1):
		_player = load("res://scripts/entities/player.gd").new()
		_player.player_id = seat
		_player.position = Vector2(180 - 40 * seat, 387)
		_world.add_child(_player)
	_boss = load("res://scripts/entities/mini_boss.gd").new()
	_boss.position = Vector2(540, 300)
	_boss.mid_boss_defeated.connect(func(_pos: Vector2) -> void:
		_defeats += 1
		_stolen = _boss.ring_stolen
	)
	_world.add_child(_boss)


func _return_banana() -> bool:
	for _i in range(120):
		await physics_frame
		if _world.get_children().any(func(n: Node) -> bool: return n.has_method("deflect_by_player")):
			break
	for _i in range(3):
		await physics_frame
	_key(KEY_RIGHT, true)
	await physics_frame
	_key(KEY_RIGHT, false)
	for _i in range(40):
		await physics_frame
		if _boss.ring_time_left > 0:
			break
	return _check(
		_boss.ring_time_left > 1.4 and _boss.hp == _boss.max_hp - 45,
		"Returning a real salvo opens the ring"
	)


func _dash() -> void:
	var right := KEY_L if _player.player_id == 1 else KEY_D
	var dash := KEY_O if _player.player_id == 1 else KEY_SHIFT
	_key(right, true)
	for _i in range(30):
		if _boss.position.x - _player.position.x < 175.0:
			break
		await physics_frame
	_key(dash, true)
	await physics_frame
	_key(dash, false)
	for _i in range(16):
		await physics_frame
	_key(right, false)


func _run() -> void:
	_data = root.get_node("GameData")
	var path := ProjectSettings.globalize_path(_data.save_path).simplify_path()
	var live := ProjectSettings.globalize_path(_data.SAVE_PATH).simplify_path()
	if _data.save_path.begins_with("user://") or path.nocasecmp_to(live) == 0:
		printerr("[SILVERBACK] Supply a scratch --save-path")
		quit(2)
		return
	for coop in [false, true]:
		_set_up(coop)
		if await _return_banana():
			await _dash()
			_check(
				_stolen and _defeats == 1 and _data.stage_kills == 1,
				"P2 finishes P1 return" if coop else "Wheelie steals ring once"
			)
	_set_up()
	if await _return_banana():
		for _i in range(95):
			await physics_frame
		_check(_boss.ring_time_left == 0.0, "Window expires")
		var hp: float = _boss.hp
		await _dash()
		_check(_defeats == 0 and _boss.hp == hp - 36, "Late wheelie does normal damage")
	_set_up()
	_key(KEY_RIGHT, true)
	for _i in range(300):
		await physics_frame
		if _defeats > 0:
			break
	_key(KEY_RIGHT, false)
	_check(not _stolen and _defeats == 1 and _data.stage_kills == 1, "Regular defeat still counts")
	if not _failed:
		print("[SILVERBACK] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
