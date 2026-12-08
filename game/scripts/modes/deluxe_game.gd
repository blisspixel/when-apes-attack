extends Node2D

## 2026+ Deluxe Campaign Controller — Planet Simia-9 (All 5 Acts + Endless Mode!)
## Builds each stage dynamically around the authentic July 2000 backgrounds,
## platforms, conveyor belts, Bananalator 336 power cores, weapon unlock crates,
## "DOG POOP MAKES ME CRY" Easter egg sign, and the Stage 5 KING BANANALATOR Boss!

signal return_to_menu

var _stage: Dictionary
var _world_draw: Node2D
var _player: CharacterBody2D
var _player2: CharacterBody2D = null
var _camera: Camera2D
var _hud: CanvasLayer
var _cutscene: CanvasLayer

var _spawn_timer: float = 0.8
var _stage_cleared: bool = false
var _cores_remaining: int = 0
var _mid_boss_spawned: bool = false
var _mid_boss_alive: bool = false
var _boss_spawned: bool = false
var _exit_x: float = 2000.0
var _bg_tex: Texture2D
var _conveyors: Array = []
var _conveyor_dir_mult: float = 1.0
var _platforms: Array = []
var _conveyor_anim: float = 0.0
var _paused: bool = false
var _game_over: bool = false
var _suppress_cutscenes: bool = false

var _player_script := preload("res://scripts/entities/player.gd")
var _enemy_script := preload("res://scripts/entities/enemy_monkey.gd")
var _mini_boss_script := preload("res://scripts/entities/mini_boss.gd")
var _boss_script := preload("res://scripts/entities/boss_bananalator.gd")
var _pickup_script := preload("res://scripts/entities/pickup.gd")
var _prop_script := preload("res://scripts/entities/destructible_prop.gd")
var _hud_script := preload("res://scripts/ui/hud.gd")
var _cutscene_script := preload("res://scripts/ui/cutscene_overlay.gd")


func _ready() -> void:
	_suppress_cutscenes = ("--smoke-test" in OS.get_cmdline_user_args()) or ("--capture-screenshots" in OS.get_cmdline_user_args())
	_hud = CanvasLayer.new()
	_hud.set_script(_hud_script)
	add_child(_hud)
	_hud.shop_continue_pressed.connect(_on_shop_continue)
	_hud.resume_pressed.connect(_toggle_pause)
	_hud.restart_pressed.connect(_restart_stage)
	_hud.menu_pressed.connect(_go_menu)

	_cutscene = CanvasLayer.new()
	_cutscene.set_script(_cutscene_script)
	add_child(_cutscene)

	_load_stage(GameData.stage_index)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("pause_game") and not _game_over:
			_toggle_pause()


func _toggle_pause() -> void:
	_paused = not _paused
	get_tree().paused = _paused
	_hud.set_paused_ui(_paused)


func _restart_stage() -> void:
	get_tree().paused = false
	_paused = false
	_game_over = false
	if GameData.lives <= 0:
		GameData.reset_run(GameData.stage_index, GameData.endless_mode, GameData.coop_mode)
	_load_stage(GameData.stage_index)


func _go_menu() -> void:
	get_tree().paused = false
	_paused = false
	return_to_menu.emit()


func _on_shop_continue() -> void:
	get_tree().paused = false
	GameData.stage_index += 1
	if GameData.stage_index >= GameData.STAGES.size():
		GameData.stage_index = 0
	_load_stage(GameData.stage_index)


func _load_stage(idx: int) -> void:
	# Clean previous stage world children (keep _hud and _cutscene)
	for c in get_children():
		if c != _hud and c != _cutscene:
			c.queue_free()
	_player2 = null

	_stage = GameData.STAGES[clampi(idx, 0, GameData.STAGES.size() - 1)]
	_bg_tex = load(_stage["bg"])
	_platforms = _stage["platforms"]
	_conveyors = _stage["conveyors"]
	_conveyor_dir_mult = 1.0
	_stage_cleared = false
	_mid_boss_spawned = false
	_mid_boss_alive = false
	_boss_spawned = false
	_cores_remaining = 0
	GameData.stage_kills = 0
	_exit_x = float(_stage["width"]) - 160.0
	_spawn_timer = 1.0

	AudioEngine.play_music(_stage["music"])
	_hud.show_stage_intro(_stage)
	_hud.update_boss_bar(0.0, 1.0, 1)
	_hud.set_paused_ui(false)

	# Play MS-Paint-Punk Comic Cutscenes on key story acts!
	if not _suppress_cutscenes and not GameData.endless_mode:
		if idx == 0:
			_cutscene.play_cutscene("intro_crash")
		elif idx == 3:
			_cutscene.play_cutscene("pre_banana_plant")

	# Background + Platforms + Conveyor renderer node
	_world_draw = Node2D.new()
	_world_draw.z_index = -10
	add_child(_world_draw)
	_world_draw.draw.connect(_draw_world)

	# Build solid floor, walls, and one-way jumpable platforms!
	_build_world_colliders()

	# Spawn Frodo (P1)!
	_player = CharacterBody2D.new()
	_player.set_script(_player_script)
	_player.set("player_id", 0)
	_player.global_position = Vector2(120.0, float(_stage["ground_y"]) - 40.0)
	_player.set("gravity_scale", float(_stage["gravity_scale"]))
	_player.set("stage_width", float(_stage["width"]))
	_player.player_died.connect(_on_player_died)
	add_child(_player)

	# Spawn TURBO-CHAIR P2 in Local 2-Player Couch Co-Op mode!
	if GameData.coop_mode:
		_player2 = CharacterBody2D.new()
		_player2.set_script(_player_script)
		_player2.set("player_id", 1)
		_player2.global_position = Vector2(185.0, float(_stage["ground_y"]) - 40.0)
		_player2.set("gravity_scale", float(_stage["gravity_scale"]))
		_player2.set("stage_width", float(_stage["width"]))
		_player2.player_died.connect(_on_player_died)
		add_child(_player2)

	# Camera tracking Frodo smoothly across the 2240/3200/1280px worlds
	_camera = Camera2D.new()
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(_stage["width"])
	_camera.limit_bottom = 540
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 8.0
	add_child(_camera)
	_camera.make_current()

	# Spawn stage weapon unlock crate (Shotgun Act 2, Minigun Act 3, Lasergun Act 4)
	var unlock_w: String = _stage["unlock_weapon"]
	if unlock_w != "" and not GameData.weapons[unlock_w]["have"]:
		var crate := Area2D.new()
		crate.set_script(_pickup_script)
		crate.global_position = Vector2(360.0, float(_stage["ground_y"]) - 40.0)
		crate.set("kind", "weapon")
		crate.set("weapon_id", unlock_w)
		crate.set("ground_y", float(_stage["ground_y"]))
		add_child(crate)

	# Spawn explosive banana barrels scattered across the stage
	var stage_w := float(_stage["width"])
	var gx := float(_stage["ground_y"])
	var barrel_x := 560.0
	while barrel_x < stage_w - 300.0:
		var barrel := Area2D.new()
		barrel.set_script(_prop_script)
		barrel.global_position = Vector2(barrel_x, gx - 22.0)
		barrel.set("prop_kind", "barrel")
		add_child(barrel)
		barrel_x += randf_range(520.0, 740.0)

	# Act 4 special setpieces: "DOG POOP MAKES ME CRY" sign + 3 Bananalator 336 Power Cores!
	if _stage["has_sign"]:
		var sign_prop := Area2D.new()
		sign_prop.set_script(_prop_script)
		sign_prop.global_position = Vector2(230.0, gx - 46.0)
		sign_prop.set("prop_kind", "sign")
		add_child(sign_prop)

	if _stage["has_bananalator"]:
		_cores_remaining = 3
		for core_pos in [Vector2(1140, 260), Vector2(1300, 388), Vector2(1460, 260)]:
			var core := Area2D.new()
			core.set_script(_prop_script)
			core.global_position = core_pos
			core.set("prop_kind", "core")
			core.prop_destroyed.connect(_on_prop_destroyed)
			add_child(core)

	# Hidden Simia-9 Lore Terminal perched on an upper platform!
	var lid: String = str(_stage.get("lore_id", ""))
	if lid != "" and _platforms.size() >= 2:
		var plat: Rect2 = _platforms[1]
		var term := Area2D.new()
		term.set_script(_prop_script)
		term.global_position = Vector2(plat.position.x + plat.size.x * 0.5, plat.position.y - 24.0)
		term.set("prop_kind", "terminal")
		term.set("lore_id", lid)
		term.lore_activated.connect(_on_lore_activated)
		add_child(term)

	# Act 5 Final Boss: KING BANANALATOR!
	if _stage["is_boss"]:
		_spawn_boss()

	_update_objective_text()


func _build_world_colliders() -> void:
	var stage_w := float(_stage["width"])
	var gx := float(_stage["ground_y"])

	var world_body := StaticBody2D.new()
	world_body.collision_layer = 1
	world_body.collision_mask = 0
	add_child(world_body)

	# Main ground collider
	var floor_col := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(stage_w + 200.0, 140.0)
	floor_col.shape = floor_rect
	floor_col.position = Vector2(stage_w * 0.5, gx + 70.0)
	world_body.add_child(floor_col)

	# Left & Right stage boundary walls
	for wx in [-20.0, stage_w + 20.0]:
		var wall := CollisionShape2D.new()
		var wrect := RectangleShape2D.new()
		wrect.size = Vector2(40.0, 600.0)
		wall.shape = wrect
		wall.position = Vector2(wx, 270.0)
		world_body.add_child(wall)

	# Jumpable one-way platforms (so Frodo can jetpack right up through them!)
	for p in _platforms:
		var r: Rect2 = p
		var plat_body := StaticBody2D.new()
		plat_body.collision_layer = 1
		plat_body.collision_mask = 0
		var pcol := CollisionShape2D.new()
		var prect := RectangleShape2D.new()
		prect.size = r.size
		pcol.shape = prect
		pcol.position = r.position + r.size * 0.5
		pcol.one_way_collision = true
		plat_body.add_child(pcol)
		add_child(plat_body)


func _process(delta: float) -> void:
	if _game_over or _player == null or not is_instance_valid(_player):
		return

	_conveyor_anim += delta
	_world_draw.queue_redraw()
	queue_redraw() # Updates neon aim crosshair

	# Smooth camera with look-ahead + Dynamic Co-Op midpoint & zoom + trauma shake!
	if GameData.coop_mode and _player2 != null and is_instance_valid(_player2):
		var mid_x := (_player.global_position.x + _player2.global_position.x) * 0.5
		var sep := absf(_player.global_position.x - _player2.global_position.x)
		var target_zoom := clampf(1.0 - maxf(0.0, sep - 420.0) / 1400.0, 0.78, 1.0)
		_camera.zoom = _camera.zoom.lerp(Vector2(target_zoom, target_zoom), delta * 4.5)
		_camera.global_position = Vector2(mid_x, 270.0) + Juice.get_shake_offset()
	else:
		_camera.zoom = Vector2.ONE
		var look_ahead := Vector2(_player.facing * 95.0, 0.0)
		var target_cam := Vector2(_player.global_position.x, 270.0) + look_ahead
		_camera.global_position = target_cam + Juice.get_shake_offset()

	# Update HUD jetpack fuel gauge
	_hud.set_jet_fuel(_player.jet_fuel, _player.max_jet_fuel)

	# Conveyor belt push in Act 4 & 5 for ALL active players!
	for p_node in get_tree().get_nodes_in_group("player"):
		if p_node is CharacterBody2D and p_node.is_on_floor():
			for c in _conveyors:
				var r: Rect2 = c["rect"]
				if p_node.global_position.x >= r.position.x and p_node.global_position.x <= r.position.x + r.size.x:
					if absf(p_node.global_position.y - r.position.y) < 55.0:
						p_node.conveyor_push = float(c["speed"]) * _conveyor_dir_mult

	# Enemy spawning (scaled up in 2P Co-Op!)
	if not _stage_cleared and not _stage["is_boss"]:
		_spawn_timer -= delta
		var active_enemies := get_tree().get_nodes_in_group("enemies").size()
		var max_e := int(_stage["max_enemies"]) + (2 if GameData.endless_mode else 0) + (2 if GameData.coop_mode else 0)
		if _spawn_timer <= 0.0 and active_enemies < max_e:
			_spawn_enemy()
			_spawn_timer = maxf(0.5, float(_stage["spawn_rate"]) * (0.85 if GameData.endless_mode else 1.0) * (0.82 if GameData.coop_mode else 1.0))

	# Check reaching stage exit / BOSS door after clearing objective
	if _stage_cleared and not _stage["is_boss"] and not GameData.endless_mode:
		if _player.global_position.x >= _exit_x - 50.0:
			_complete_stage()


func _draw() -> void:
	# Draw crisp neon aiming reticle (follows mouse cursor OR right-stick aim on gamepad!)
	if _player != null and is_instance_valid(_player) and not _paused and not _game_over:
		var mp: Vector2 = (_player.global_position + Vector2(0, -10) + (_player.get("aim_dir") as Vector2) * 120.0) if GameData.using_gamepad else get_global_mouse_position()
		var wcol: Color = GameData.WEAPONS[GameData.active_weapon]["color"]
		draw_arc(mp, 11.0, 0.0, TAU, 24, wcol, 2.0)
		draw_line(mp + Vector2(-16, 0), mp + Vector2(-6, 0), wcol, 2.0)
		draw_line(mp + Vector2(6, 0), mp + Vector2(16, 0), wcol, 2.0)
		draw_line(mp + Vector2(0, -16), mp + Vector2(0, -6), wcol, 2.0)
		draw_line(mp + Vector2(0, 6), mp + Vector2(0, 16), wcol, 2.0)
		draw_circle(mp, 2.2, Color.WHITE)


func _draw_world() -> void:
	var stage_w := float(_stage["width"])
	var accent: Color = _stage["accent"]

	# Draw the authentic July 2000 stage background across y = 0..480 (preserving full aspect!)
	if _bg_tex != null:
		if _stage["tile_bg"]:
			var tx := 0.0
			var bw := float(_bg_tex.get_width())
			while tx < stage_w:
				_world_draw.draw_texture_rect(_bg_tex, Rect2(tx, 0, bw, 480.0), false)
				tx += bw
		else:
			_world_draw.draw_texture_rect(_bg_tex, Rect2(0, 0, stage_w, 480.0), false)

	# Draw crisp MS-Paint-Punk platforms with neon under-glow
	for p in _platforms:
		var r: Rect2 = p
		_world_draw.draw_rect(Rect2(r.position + Vector2(0, 4), r.size), Color(0, 0, 0, 0.35))
		_world_draw.draw_rect(r, Color(0.14, 0.17, 0.27))
		_world_draw.draw_rect(Rect2(r.position, Vector2(r.size.x, 6)), accent)
		_world_draw.draw_rect(r, Color.BLACK, false, 3.0)

	# Draw animated factory conveyor belts (Stage 4 & 5!)
	for c in _conveyors:
		var r: Rect2 = c["rect"]
		var spd: float = float(c["speed"]) * _conveyor_dir_mult
		_world_draw.draw_rect(r, Color(0.18, 0.2, 0.26))
		_world_draw.draw_rect(r, Color.BLACK, false, 3.0)
		var step := 28.0
		var shift := fposmod(_conveyor_anim * spd, step)
		var x := r.position.x + shift
		while x < r.position.x + r.size.x - 6.0:
			var dir := 1.0 if spd >= 0.0 else -1.0
			var cy := r.position.y + r.size.y * 0.5
			_world_draw.draw_line(Vector2(x - dir * 5.0, cy - 4.0), Vector2(x + dir * 5.0, cy), Color(1.0, 0.85, 0.1), 2.5)
			_world_draw.draw_line(Vector2(x - dir * 5.0, cy + 4.0), Vector2(x + dir * 5.0, cy), Color(1.0, 0.85, 0.1), 2.5)
			x += step

	# Draw pulsing Exit Portal / BOSS Door beacon once stage objective is complete!
	if _stage_cleared and not _stage["is_boss"] and not GameData.endless_mode:
		var pulse := 0.5 + 0.5 * sin(_conveyor_anim * 7.0)
		var portal_pos := Vector2(_exit_x, float(_stage["ground_y"]) - 72.0)
		_world_draw.draw_circle(portal_pos, 52.0 + pulse * 14.0, Color(accent.r, accent.g, accent.b, 0.26))
		_world_draw.draw_arc(portal_pos, 42.0 + pulse * 8.0, 0.0, TAU, 32, accent, 5.0)
		_world_draw.draw_arc(portal_pos, 26.0, 0.0, TAU, 24, Color.WHITE, 3.0)


func _spawn_enemy(forced_pos: Vector2 = Vector2.ZERO) -> void:
	var kinds: Array = _stage["enemies"]
	var k: String = kinds[randi() % kinds.size()]
	var e := CharacterBody2D.new()
	e.set_script(_enemy_script)
	e.set("kind", k)
	e.set("stage_width", float(_stage["width"]))
	e.set("gravity_scale", float(_stage["gravity_scale"]))
	e.set("ground_y", float(_stage["ground_y"]))

	if forced_pos != Vector2.ZERO:
		e.global_position = forced_pos
	else:
		# Spawn just outside Frodo's current screen view so apes charge in cleanly!
		var side := 1.0 if randf() < 0.72 else -1.0
		var sx := clampf(_player.global_position.x + side * randf_range(440.0, 580.0), 60.0, float(_stage["width"]) - 60.0)
		e.global_position = Vector2(sx, float(_stage["ground_y"]) - 55.0)

	e.enemy_killed.connect(_on_enemy_killed)
	add_child(e)


func _spawn_boss() -> void:
	if _boss_spawned:
		return
	_boss_spawned = true
	var boss := CharacterBody2D.new()
	boss.set_script(_boss_script)
	boss.global_position = Vector2(960.0, 260.0)
	boss.set("arena_width", float(_stage["width"]))
	boss.set("gravity_scale", float(_stage["gravity_scale"]))
	boss.boss_hp_changed.connect(func(hp: float, mhp: float, ph: int) -> void:
		_hud.update_boss_bar(hp, mhp, ph)
	)
	boss.summon_minions.connect(func(bpos: Vector2) -> void:
		if get_tree().get_nodes_in_group("enemies").size() < 5:
			_spawn_enemy(Vector2(240.0, 320.0)) # Emerges from the yellow pyramid door!
			_spawn_enemy(Vector2(clampf(bpos.x - 120.0, 120.0, 1100.0), 320.0))
	)
	boss.boss_defeated.connect(_on_boss_defeated)
	add_child(boss)


func _on_enemy_killed(_pos: Vector2, _kind: String) -> void:
	_check_stage_objective()


func _on_prop_destroyed(prop_kind: String, _pos: Vector2) -> void:
	if prop_kind == "core":
		_cores_remaining = maxi(0, _cores_remaining - 1)
		_check_stage_objective()


func _on_lore_activated(lore_id: String) -> void:
	var info := GameData.discover_lore(lore_id)
	if not info.is_empty():
		_hud.show_lore_toast(str(info["title"]), str(info["text"]))


func _spawn_mid_boss(mid_id: String) -> void:
	_mid_boss_spawned = true
	_mid_boss_alive = true
	if _stage["has_bananalator"]:
		_conveyor_dir_mult = -1.35 # Factory Overdrive reverses conveyor belts!
	var mb := CharacterBody2D.new()
	mb.set_script(_mini_boss_script)
	mb.set("boss_id", mid_id)
	mb.set("stage_width", float(_stage["width"]))
	mb.set("gravity_scale", float(_stage["gravity_scale"]))
	mb.set("ground_y", float(_stage["ground_y"]))
	var spawn_x := clampf(_player.global_position.x + 360.0, 200.0, float(_stage["width"]) - 200.0)
	mb.global_position = Vector2(spawn_x, float(_stage["ground_y"]) - 120.0)
	mb.mid_boss_hp_changed.connect(func(bname: String, hp: float, mhp: float) -> void:
		_hud.update_named_boss_bar(bname, hp, mhp)
	)
	mb.mid_boss_defeated.connect(func(_pos: Vector2) -> void:
		_mid_boss_alive = false
		_check_stage_objective()
	)
	add_child(mb)
	_update_objective_text()


func _check_stage_objective() -> void:
	if _stage["is_boss"] or GameData.endless_mode:
		_update_objective_text()
		return
	var goal := int(_stage["kills_goal"])
	if GameData.stage_kills >= goal and _cores_remaining <= 0:
		var mid_id: String = str(_stage.get("mid_boss", ""))
		if mid_id != "" and not _mid_boss_spawned:
			_spawn_mid_boss(mid_id)
			return
		if not _mid_boss_alive and not _stage_cleared:
			_stage_cleared = true
			AudioEngine.play_synth("unlock", 0.95, 1.05, -2.0)
			Juice.add_shake(0.3)
			Juice.spawn_floating_text(self, _player.global_position + Vector2(0, -70), "EXIT UNLOCKED! ROLL RIGHT >>>", Color(0.25, 1.0, 0.35), 22)
	_update_objective_text()


func _update_objective_text() -> void:
	if GameData.endless_mode:
		_hud.set_objective("ENDLESS HORDE · KILLS: %d" % GameData.total_kills, false)
	elif _stage["is_boss"]:
		_hud.set_objective("FINAL ACT · DEFEAT KING BANANALATOR!", false)
	elif _mid_boss_alive:
		_hud.set_objective("%s · DEFEAT ACT MID-BOSS!" % _stage["code"], false)
	elif _stage_cleared:
		var target_txt := "ENTER BOSS DOOR >>>" if _stage["has_bananalator"] else "ROLL TO EXIT >>>"
		_hud.set_objective("%s · %s" % [_stage["code"], target_txt], true)
	elif _cores_remaining > 0:
		_hud.set_objective("%s · APES %d/%d · CORES %d/3" % [_stage["code"], mini(GameData.stage_kills, int(_stage["kills_goal"])), int(_stage["kills_goal"]), 3 - _cores_remaining], false)
	else:
		_hud.set_objective("%s · APES %d/%d" % [_stage["code"], GameData.stage_kills, int(_stage["kills_goal"])], false)


func _complete_stage() -> void:
	get_tree().paused = true
	AudioEngine.play_synth("unlock", 1.0, 1.15, -2.0)
	_hud.open_shop()


func _on_boss_defeated(_pos: Vector2) -> void:
	_stage_cleared = true
	_hud.update_boss_bar(0.0, 1.0, 3)
	await get_tree().create_timer(1.4).timeout
	_game_over = true
	AudioEngine.play_music("menu")
	if not _suppress_cutscenes:
		_cutscene.play_cutscene("victory_escape")
		await _cutscene.cutscene_finished
	get_tree().paused = true
	_hud.show_victory()


func _on_player_died() -> void:
	_game_over = true
	get_tree().paused = true
	AudioEngine.play_music("none")
	_hud.show_gameover()
