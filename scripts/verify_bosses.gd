extends SceneTree

## Verify distinct mid-boss counter openings, conveyor jamming, and King Bananalator polish (#13, #18).

var _data: Node
var _main: Node
var _world: Node2D
var _failed := false


func _initialize() -> void:
	create_timer(30.0).timeout.connect(func() -> void:
		printerr("[BOSSES] Timed out")
		quit(2)
	)
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	print("[BOSSES] ", "PASS " if ok else "FAIL ", label)
	_failed = _failed or not ok
	return ok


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


func _spawn_player(pid: int, pos: Vector2) -> CharacterBody2D:
	var p: CharacterBody2D = load("res://scripts/entities/player.gd").new()
	p.player_id = pid
	p.position = pos
	_world.add_child(p)
	return p


func _spawn_mid_boss(bid: String, pos: Vector2) -> CharacterBody2D:
	var mb: CharacterBody2D = load("res://scripts/entities/mini_boss.gd").new()
	mb.boss_id = bid
	mb.position = pos
	_world.add_child(mb)
	return mb


func _test_vine_mech() -> void:
	_build_floor_world()
	_spawn_player(0, Vector2(200, 387))
	var boss := _spawn_mid_boss("vine_mech", Vector2(540, 340))
	await physics_frame
	var start_hp: float = boss.hp
	boss.take_damage(45.0, Vector2.RIGHT * 350.0, "banana_parry")
	_check(
		boss.counter_window > 1.4 and boss.counter_hits == 1 and is_equal_approx(boss.hp, start_hp - 45.0),
		"Vine-Stalker parry opens 2x counter window"
	)
	boss.take_damage(16.0, Vector2.RIGHT * 130.0, "pistol")
	_check(is_equal_approx(boss.hp, start_hp - 45.0 - 32.0), "Vine-Stalker takes double follow-up damage")


func _test_cyber_tank() -> void:
	_build_floor_world()
	_spawn_player(0, Vector2(200, 387))
	var boss := _spawn_mid_boss("cyber_tank", Vector2(540, 200))
	await physics_frame
	boss._facing_right = false
	var start_hp: float = boss.hp
	# Frontal shot from left moving right opposes facing (-1) -> reduced to 0.75x
	boss.take_damage(16.0, Vector2.RIGHT * 130.0, "pistol")
	_check(
		boss.counter_window == 0.0 and is_equal_approx(boss.hp, start_hp - 12.0),
		"Hover-Tank frontal shield mitigates direct shots"
	)
	# Rear flank shot from right moving left matches facing (-1) -> 1.75x + opens counter window
	boss.take_damage(16.0, Vector2.LEFT * 130.0, "pistol")
	_check(
		boss.counter_window > 1.2 and boss.counter_hits == 1 and is_equal_approx(boss.hp, start_hp - 12.0 - 28.0),
		"Hover-Tank rear plug takes bonus damage and exposes counter window"
	)
	boss.take_damage(16.0, Vector2.RIGHT * 130.0, "pistol")
	_check(
		is_equal_approx(boss.hp, start_hp - 12.0 - 28.0 - 32.0),
		"Hover-Tank takes double follow-up damage while exposed"
	)


func _test_warden() -> void:
	_build_floor_world()
	_spawn_player(0, Vector2(200, 387))
	var boss := _spawn_mid_boss("elevator_warden", Vector2(540, 185))
	await physics_frame
	var start_y: float = boss.position.y
	var start_hp: float = boss.hp
	boss.take_damage(45.0, Vector2.RIGHT * 350.0, "banana_parry")
	_check(boss.counter_window > 1.4 and boss.counter_hits == 1, "Warden parry trips orbital winch")
	for _i in 45:
		await physics_frame
	_check(boss.position.y > start_y + 70.0, "Tripped Warden drops down to deck height")
	boss.take_damage(16.0, Vector2.RIGHT * 130.0, "pistol")
	_check(is_equal_approx(boss.hp, start_hp - 45.0 - 32.0), "Tripped Warden takes double follow-up damage")


func _test_overseer_conveyor_jam() -> void:
	if _world:
		_world.free()
		_world = null
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	_main._start_deluxe(3, false, false)
	await process_frame
	var scene: Node = _main._active_scene
	scene._hud.hide_stage_intro()
	scene._spawn_mid_boss("bananalator_overseer")
	await process_frame
	await process_frame
	var mb: Node = scene._mid_boss
	_check(
		mb != null and is_equal_approx(scene._effective_conveyor_mult(), -1.35),
		"Act 4 Overdrive reverses factory belts"
	)
	var start_hp: float = mb.hp
	mb.take_damage(45.0, Vector2.RIGHT * 350.0, "banana_parry")
	_check(
		mb.counter_window > 1.5 and mb.counter_hits == 1 and is_equal_approx(scene._effective_conveyor_mult(), 0.0),
		"Jammed Overseer halts factory conveyors"
	)
	mb.take_damage(16.0, Vector2.RIGHT * 130.0, "pistol")
	_check(is_equal_approx(mb.hp, start_hp - 45.0 - 32.0), "Jammed Overseer takes double follow-up damage")
	_main._show_menu()
	await process_frame
	_main.free()
	_main = null


func _test_king_bananalator() -> void:
	_build_floor_world()
	_data.coop_mode = true
	var p1 := _spawn_player(0, Vector2(460, 387))
	var p2 := _spawn_player(1, Vector2(540, 387))
	var king: CharacterBody2D = load("res://scripts/entities/boss_bananalator.gd").new()
	king.position = Vector2(820, 310)
	_world.add_child(king)
	await physics_frame

	var prev_flash: bool = _data.hit_flash
	_data.hit_flash = false
	king.take_damage(16.0, Vector2.RIGHT, "pistol")
	await physics_frame
	_check(
		is_equal_approx(float(king._shader_mat.get_shader_parameter("flash_amount")), 0.0),
		"King honors hit_flash disabled setting"
	)
	_data.hit_flash = prev_flash

	king._state = "beam_windup"
	king._state_timer = 0.5
	var hp_before: float = king.hp
	king.take_damage(45.0, Vector2.RIGHT, "banana_parry")
	_check(
		is_equal_approx(king.hp, hp_before - 70.0) and king.counter_hits == 1 and king._state == "recoil",
		"King parry interrupts beam windup and adds bonus damage"
	)

	# Verify co-op beam checks every living player along the beam path
	p1.position = Vector2(500, 262)
	p2.position = Vector2(400, 262)
	king.position = Vector2(820, 310)
	king._state = "beam_fire"
	king._state_timer = 0.5
	king._beam_angle = PI
	var h1: int = _data.health
	var h2: int = _data.p2_health
	await physics_frame
	_check(_data.health < h1 and _data.p2_health < h2, "King beam hits both living co-op riders")
	_data.coop_mode = false


func _run() -> void:
	_data = root.get_node("GameData")
	if _data.is_player_save():
		printerr("[BOSSES] Supply a scratch --save-path")
		quit(2)
		return
	await _test_vine_mech()
	await _test_cyber_tank()
	await _test_warden()
	await _test_overseer_conveyor_jam()
	await _test_king_bananalator()
	if _world:
		_world.free()
	if not _failed:
		print("[BOSSES] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
