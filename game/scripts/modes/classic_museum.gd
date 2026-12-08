extends Node2D

## Bonus "2000 Camp Museum Mode" — A loving, faithful 640x480 / 20 FPS recreation of
## the original July 28, 2000 DigiPen camp Frodo.exe (complete with original quirks,
## Win98 window chrome, and dry original mic-recorded WAVs!).

signal exit_museum

const OFFSET := Vector2(160, 38) # Centers 640x480 inside our 960x540 viewport!
const TICK_TIME := 0.05 # Authentic Wait(50) -> 20 FPS!

var _tick_acc: float = 0.0
var _mode: int = 0 # 0=title, 1=menu, 2=game, 3=credits, 4=controls, 5=pause, 6=gameover
var _wait_timer: float = 1.0

# Authentic 2000 globals from main.cpp / init.cpp / hero.cpp / enemies.cpp
var _frodo_pos := Vector2(320, 300)
var _frodo_frame: int = 0
var _jump: int = 0
var _in_air: bool = false
var _fire_rate: int = 0
var _fired: bool = false
var _health: int = 100
var _lives: int = 3
var _kills: int = 0
var _kills_rem: int = 10
var _level: int = 1
var _hit_delay: int = 0

var _monkeys: Array[Dictionary] = []
var _dead_monkeys: Array[Dictionary] = []
var _bullets: Array[Dictionary] = []
var _bullet_count: int = 0
var _new_guy: int = 0

var _tex_title: Texture2D
var _tex_menu: Texture2D
var _tex_bg: Texture2D
var _tex_controls: Texture2D
var _tex_credits: Texture2D
var _tex_pause: Texture2D
var _tex_gameover: Texture2D
var _tex_frodo: Texture2D
var _tex_monkey: Texture2D
var _tex_mdeath: Texture2D
var _tex_bullet: Texture2D


func _ready() -> void:
	AudioEngine.play_music("none") # Original 2000 game had zero music — just raw mic WAVs!
	_tex_title = load("res://assets/bg/title.png")
	_tex_menu = load("res://assets/bg/menu.png")
	_tex_bg = load("res://assets/bg/jungle.png")
	_tex_controls = load("res://assets/bg/controls.png")
	_tex_credits = load("res://assets/bg/credits.png")
	_tex_pause = load("res://assets/bg/pause.png")
	_tex_gameover = load("res://assets/bg/gameover.png")
	_tex_frodo = load("res://assets/sprites/frodo.png")
	_tex_monkey = load("res://assets/sprites/monkey.png")
	_tex_mdeath = load("res://assets/sprites/mdeath.png")
	_tex_bullet = load("res://assets/sprites/bullet.png")

	_init_2000_state()


func _init_2000_state() -> void:
	_frodo_pos = Vector2(320, 300)
	_frodo_frame = 0
	_jump = 0
	_in_air = false
	_fire_rate = 0
	_fired = false
	_health = 100
	_lives = 3
	_kills = 0
	_kills_rem = 10
	_level = 1
	_hit_delay = 0
	_bullet_count = 0
	_new_guy = 0
	_monkeys.clear()
	_dead_monkeys.clear()
	for _i in range(5):
		_monkeys.append({
			"active": false,
			"x": 81.0,
			"y": 300.0,
			"goal_x": 320.0,
			"goal_y": 700.0,
			"speed": 10.0,
			"new_move": true,
			"dir_id": 0, # 0=left, 5=right
			"count": 0,
		})
		_dead_monkeys.append({"active": false, "x": 0.0, "y": 0.0, "count": 0})
	_bullets.clear()
	for _i in range(3):
		_bullets.append({"dir": 0, "x": 0.0, "y": 0.0})


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			exit_museum.emit()
		elif event.keycode == KEY_P and (_mode == 2 or _mode == 5):
			_mode = 5 if _mode == 2 else 2
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _mode == 1:
			var m := get_local_mouse_position() - OFFSET
			# Exact original pixel click hotspots from archive-2000/frodo/init.cpp:136-143!
			if m.y > 397 and m.y < 476 and m.x > 172 and m.x < 379:
				_init_2000_state()
				_mode = 2
			elif m.y > 397 and m.y < 476 and m.x > 389 and m.x < 506:
				exit_museum.emit()
			elif m.y > 437 and m.y < 474 and m.x > 15 and m.x < 156:
				_mode = 4
				_wait_timer = 4.0
			elif m.y > 397 and m.y < 476 and m.x > 516 and m.x < 633:
				_mode = 3
				_wait_timer = 4.0
			queue_redraw()


func _process(delta: float) -> void:
	if _mode == 0 or _mode == 3 or _mode == 4 or _mode == 6:
		_wait_timer -= delta
		if _wait_timer <= 0.0:
			if _mode == 6:
				_mode = 1
			else:
				_mode = 1
			queue_redraw()
		return

	if _mode != 2:
		return

	_tick_acc += delta
	while _tick_acc >= TICK_TIME:
		_tick_acc -= TICK_TIME
		_step_2000_frame()
	queue_redraw()


func _step_2000_frame() -> void:
	# Hero movement & animation (faithful to hero.cpp!)
	if Input.is_key_pressed(KEY_D):
		_frodo_pos.x += 10.0
		_frodo_frame = 0
	if Input.is_key_pressed(KEY_A):
		_frodo_pos.x -= 10.0
		_frodo_frame = 3

	if _fire_rate >= 10:
		_fire_rate = 0
		_fired = false

	if _fire_rate == 0:
		var fired_dir := 0
		if Input.is_key_pressed(KEY_UP):
			fired_dir = 1
		elif Input.is_key_pressed(KEY_DOWN):
			fired_dir = 2
		elif Input.is_key_pressed(KEY_LEFT):
			fired_dir = 3
			_frodo_frame = 3
		elif Input.is_key_pressed(KEY_RIGHT):
			fired_dir = 4
			_frodo_frame = 0
		if fired_dir != 0:
			_bullets[_bullet_count]["dir"] = fired_dir
			_bullets[_bullet_count]["x"] = _frodo_pos.x + (0.0 if fired_dir == 3 else 71.0)
			_bullets[_bullet_count]["y"] = _frodo_pos.y + 20.0
			_bullet_count = (_bullet_count + 1) % 3
			_fired = true
			AudioEngine.play_wav("pistolshot", 1.0, 1.0, -2.0)

	if _fired:
		_fire_rate += 1

	if Input.is_key_pressed(KEY_SPACE) and not _in_air:
		_in_air = true

	_frodo_pos.y += 20.0
	if _in_air:
		if _jump <= 5:
			_frodo_pos.y -= 40.0
		if _jump == 10:
			_in_air = false
			_jump = 0
		_jump += 1

	# Hero barriers (collision.cpp)
	if _frodo_pos.x + 71.0 >= 630.0:
		_frodo_pos.x -= 10.0
	if _frodo_pos.x + 71.0 <= 100.0:
		_frodo_pos.x += 10.0
	if _frodo_pos.y + 70.0 >= 400.0:
		_frodo_pos.y -= 20.0

	# Classic 2000 constant-cycle frame bug preserved for museum authenticity!
	_frodo_frame += 1
	if _frodo_frame == 3 or _frodo_frame == 6:
		_frodo_frame = 0

	# Bullets (50 px/tick!)
	for b in _bullets:
		match int(b["dir"]):
			1: b["y"] -= 50.0
			2: b["y"] += 50.0
			3: b["x"] -= 50.0
			4: b["x"] += 50.0

	# Monkeys (enemies.cpp)
	_new_guy += 1
	for m in _monkeys:
		if m["active"]:
			if m["new_move"]:
				if randi_range(1, 100) <= 10:
					m["new_move"] = false
					m["goal_y"] = 150.0
			else:
				if m["y"] + 91.0 >= 391.0:
					m["new_move"] = true

			m["goal_x"] = 100.0 if int(m["dir_id"]) == 0 else 630.0
			if m["x"] + 81.0 < m["goal_x"]:
				m["dir_id"] = 5
				m["x"] += m["speed"]
			elif m["x"] + 81.0 > m["goal_x"]:
				m["dir_id"] = 0
				m["x"] -= m["speed"]

			if m["y"] + 91.0 > m["goal_y"]:
				m["y"] -= m["speed"]
			elif m["y"] + 91.0 < m["goal_y"]:
				m["y"] += m["speed"]

			if m["y"] + 91.0 <= 150.0:
				m["goal_y"] = 700.0
				m["y"] += m["speed"]
			elif m["y"] + 91.0 >= 400.0:
				m["y"] -= m["speed"]

			m["count"] = (int(m["count"]) + 1) % 5
		elif _new_guy >= 25:
			m["active"] = true
			m["x"] = float(randi_range(1, 500))
			m["y"] = 300.0
			m["goal_y"] = 700.0
			m["goal_x"] = 320.0
			_new_guy = 0

	# Bullet vs Monkey collisions
	for b in _bullets:
		if int(b["dir"]) == 0:
			continue
		var br := Rect2(b["x"], b["y"], 8, 8)
		for j in range(_monkeys.size()):
			var m := _monkeys[j]
			if not m["active"]:
				continue
			var mr := Rect2(m["x"], m["y"], 81, 91)
			if mr.intersects(br):
				_dead_monkeys[j]["active"] = true
				_dead_monkeys[j]["x"] = m["x"]
				_dead_monkeys[j]["y"] = m["y"]
				_dead_monkeys[j]["count"] = 0 if int(m["dir_id"]) == 0 else 6
				m["active"] = false
				b["dir"] = 0
				_kills += 1
				AudioEngine.play_monkey_die(true)

	# Monkey vs Frodo
	if _hit_delay == 0:
		var fr := Rect2(_frodo_pos.x, _frodo_pos.y, 71, 70)
		for m in _monkeys:
			if not m["active"]:
				continue
			if Rect2(m["x"], m["y"], 81, 91).intersects(fr):
				AudioEngine.play_hero_hit(true)
				_hit_delay = 1
				_health -= 10
				if _health <= 0:
					_health = 100
					_lives -= 1
					if _lives <= 0:
						_mode = 6
						_wait_timer = 2.0
				break
	else:
		_hit_delay += 1
		if _hit_delay >= 20:
			_hit_delay = 0

	# Dead monkeys animation
	for dm in _dead_monkeys:
		if dm["active"]:
			dm["count"] = int(dm["count"]) + 1
			if int(dm["count"]) == 6 or int(dm["count"]) == 12:
				dm["active"] = false

	# Level up (supersonic monkeys!)
	if _kills >= _kills_rem:
		_level += 1
		for m in _monkeys:
			m["speed"] += 10.0
		_kills_rem += 30 + randi_range(0, 20)


func _draw() -> void:
	# Nostalgic Windows 98 Desktop backdrop + classic titlebar!
	draw_rect(Rect2(0, 0, 960, 540), Color(0.0, 0.5, 0.5)) # Win98 Teal!
	draw_rect(Rect2(OFFSET - Vector2(4, 28), Vector2(648, 512)), Color(0.75, 0.75, 0.75))
	draw_rect(Rect2(OFFSET - Vector2(2, 26), Vector2(644, 24)), Color(0.0, 0.0, 0.52))
	var fnt := ThemeDB.fallback_font
	draw_string(fnt, OFFSET + Vector2(6, -9), "DP Game Workshop — Frodo.exe (Compiled July 28, 2000 · 20 FPS)   [ESC = Back to 2026]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

	var screen_rect := Rect2(OFFSET, Vector2(640, 480))
	match _mode:
		0:
			draw_texture_rect(_tex_title, screen_rect, false)
		1:
			draw_texture_rect(_tex_menu, screen_rect, false)
		3:
			draw_texture_rect(_tex_credits, screen_rect, false)
		4:
			draw_texture_rect(_tex_controls, screen_rect, false)
		5:
			draw_texture_rect(_tex_pause, screen_rect, false)
		6:
			draw_texture_rect(_tex_gameover, screen_rect, false)
		2:
			draw_texture_rect(_tex_bg, screen_rect, false)
			# Draw Frodo
			draw_texture_rect_region(_tex_frodo, Rect2(OFFSET + _frodo_pos, Vector2(72, 71)), Rect2(0, _frodo_frame * 71, 72, 71))
			# Draw Monkeys
			for m in _monkeys:
				if m["active"]:
					var idx := int(m["dir_id"]) + int(m["count"])
					draw_texture_rect_region(_tex_monkey, Rect2(OFFSET + Vector2(m["x"], m["y"]), Vector2(81, 92)), Rect2(0, idx * 92, 81, 92))
			# Draw Dead Monkeys
			for dm in _dead_monkeys:
				if dm["active"]:
					draw_texture_rect_region(_tex_mdeath, Rect2(OFFSET + Vector2(dm["x"], dm["y"]), Vector2(55, 91)), Rect2(0, int(dm["count"]) * 91, 55, 91))
			# Draw Bullets
			for b in _bullets:
				if int(b["dir"]) != 0:
					draw_texture_rect(_tex_bullet, Rect2(OFFSET + Vector2(b["x"], b["y"]), Vector2(8, 8)), false)
			# Authentic 2000 black bottom HUD bar (init.cpp:210-223)!
			draw_rect(Rect2(OFFSET + Vector2(0, 400), Vector2(640, 80)), Color.BLACK)
			draw_string(fnt, OFFSET + Vector2(30, 418), "Health", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.RED)
			draw_string(fnt, OFFSET + Vector2(30, 438), str(_health), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.RED)
			draw_string(fnt, OFFSET + Vector2(90, 418), "Lives", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.25, 0.55, 1.0))
			draw_string(fnt, OFFSET + Vector2(90, 438), str(_lives), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.25, 0.55, 1.0))
			draw_string(fnt, OFFSET + Vector2(304, 418), "LEVEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.CYAN)
			draw_string(fnt, OFFSET + Vector2(320, 438), str(_level), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.CYAN)
			draw_string(fnt, OFFSET + Vector2(480, 418), "Kills", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.YELLOW)
			draw_string(fnt, OFFSET + Vector2(490, 438), str(_kills), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.YELLOW)
			draw_string(fnt, OFFSET + Vector2(530, 418), "Kills Remaining", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.GREEN)
			draw_string(fnt, OFFSET + Vector2(545, 438), str(maxi(0, _kills_rem - _kills)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.GREEN)
