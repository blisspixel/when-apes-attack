extends Node2D

## 100% Faithful July 28, 2000 OG Mode ("Frodo.exe" — DigiPen Summer Camp)
## Faithfully reproduces main.cpp, init.cpp, hero.cpp, enemies.cpp, and collision.cpp
## down to exact pixel bounds, 20 FPS cadence, original quirks, and STRICTLY original
## July 2000 mic-recorded WAVs — while fixing the Bullets[3] overflow crash, making
## Controls/Credits skippable, and adding full Keyboard + Gamepad usability!

signal exit_museum

const OFFSET := Vector2(160, 30) # Centers 640x480 inside our 960x540 viewport with room for archive plaque below
const TICK_TIME := 0.05 # Authentic Wait(50) -> 20 FPS!
const ARCHIVE_PLAQUE_TEXT := "HISTORICAL ORIGINAL ARCHIVE · JULY 28, 2000 FRODO.EXE · ISOLATED FROM 2026+ CAMPAIGN"

var _tick_acc: float = 0.0
var _steps_executed: int = 0
var _mode: int = 0 # 0=title, 1=menu, 2=game, 3=credits, 4=controls, 5=pause, 6=gameover
var _wait_timer: float = 1.0
var _menu_cursor: int = 1 # Left-to-right visual order: 0=CONTROLS, 1=START, 2=EXIT, 3=CREDITS

# Exact July 2000 globals from main.cpp / init.cpp / hero.cpp / enemies.cpp / collision.cpp
var _frodo_box := Rect2(320, 300, 71, 70)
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
	# Strictly zero music in OG 2000 mode — ONLY the original July 2000 WAVs!
	AudioEngine.play_music("none")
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
	# init.cpp:62-77
	_frodo_box = Rect2(320, 300, 71, 70)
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
	for _i in range(5): # MAXMONKEYS = 5
		_monkeys.append({
			"active": false,
			"box": Rect2(0, 0, 81, 91),
			"loc": Vector2(81, 400),
			"goal": Vector2(320, 700),
			"speed": 10.0,
			"new_move": true,
			"init_id": 0, # 0=left, 5=right
			"count": 0,
		})
		_dead_monkeys.append({
			"active": false, # original used DeadMonkey.width == 1
			"box": Rect2(0, 0, 55, 90),
			"count": 0,
		})
	_bullets.clear()
	for _i in range(3): # MAXBULLETS = 3
		_bullets.append({"dir": 0, "box": Rect2(0, 0, 8, 8)})


func _unhandled_input(event: InputEvent) -> void:
	# Skip Title/Controls/Credits immediately on any click/key/button (QoL vs 5s freeze!)
	if _mode == 0 or _mode == 3 or _mode == 4:
		var is_seat0_joy: bool = (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and SeatInput.get_device_seat(event.device) == 0)
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo) or is_seat0_joy:
			get_viewport().set_input_as_handled()
			if event is InputEventKey and event.keycode == KEY_ESCAPE:
				exit_museum.emit()
				return
			_mode = 1
			queue_redraw()
			return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			exit_museum.emit()
			return
		elif event.keycode == KEY_P and (_mode == 2 or _mode == 5):
			get_viewport().set_input_as_handled()
			_mode = 5 if _mode == 2 else 2
			queue_redraw()
			return
		elif _mode == 1:
			if event.keycode == KEY_LEFT or event.keycode == KEY_A:
				get_viewport().set_input_as_handled()
				_menu_cursor = posmod(_menu_cursor - 1, 4)
				queue_redraw()
			elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
				get_viewport().set_input_as_handled()
				_menu_cursor = posmod(_menu_cursor + 1, 4)
				queue_redraw()
			elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
				get_viewport().set_input_as_handled()
				_activate_menu_choice(_menu_cursor)
				return

	elif event is InputEventJoypadButton and event.pressed:
		if SeatInput.get_device_seat(event.device) != 0:
			return
		if event.button_index == JOY_BUTTON_BACK:
			exit_museum.emit()
			return
		elif event.button_index == JOY_BUTTON_START and (_mode == 2 or _mode == 5):
			_mode = 5 if _mode == 2 else 2
			queue_redraw()
			return
		elif _mode == 1:
			if event.button_index == JOY_BUTTON_DPAD_LEFT:
				_menu_cursor = posmod(_menu_cursor - 1, 4)
				queue_redraw()
			elif event.button_index == JOY_BUTTON_DPAD_RIGHT:
				_menu_cursor = posmod(_menu_cursor + 1, 4)
				queue_redraw()
			elif event.button_index == JOY_BUTTON_A:
				_activate_menu_choice(_menu_cursor)
				return
			elif event.button_index == JOY_BUTTON_B:
				exit_museum.emit()
				return

	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _mode == 1:
			var m := get_local_mouse_position() - OFFSET
			# Exact original pixel click hotspots from archive-2000/frodo/init.cpp:136-143!
			if m.y > 437 and m.y < 474 and m.x > 15 and m.x < 156: # CONTROLS
				_activate_menu_choice(0)
			elif m.y > 397 and m.y < 476 and m.x > 172 and m.x < 379: # START
				_activate_menu_choice(1)
			elif m.y > 397 and m.y < 476 and m.x > 389 and m.x < 506: # EXIT
				_activate_menu_choice(2)
			elif m.y > 397 and m.y < 476 and m.x > 516 and m.x < 633: # CREDITS
				_activate_menu_choice(3)


func _activate_menu_choice(choice: int) -> void:
	match choice:
		0: # CONTROLS
			_mode = 4
			_wait_timer = 5.0
		1: # START
			_init_2000_state()
			_mode = 2
		2: # EXIT
			exit_museum.emit()
		3: # CREDITS
			_mode = 3
			_wait_timer = 5.0
	queue_redraw()


func _process(delta: float) -> void:
	if _mode == 0 or _mode == 3 or _mode == 4 or _mode == 6:
		_wait_timer -= delta
		if _wait_timer <= 0.0:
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
	_steps_executed += 1
	# --- 1. HeroMovement() (hero.cpp:49-157) with keyboard + Seat 0 gamepad input ---
	var move_x := clampf(Input.get_axis("move_left", "move_right") + SeatInput.get_seat_move_x(0), -1.0, 1.0)
	var right_down := Input.is_key_pressed(KEY_D) or move_x > 0.35
	var left_down := Input.is_key_pressed(KEY_A) or move_x < -0.35

	if right_down:
		_frodo_box.position.x += 10.0
		_frodo_frame = 0
	if left_down:
		_frodo_box.position.x -= 10.0
		_frodo_frame = 3

	if _bullet_count > 2:
		_bullet_count = 0

	if _fire_rate == 10:
		_fire_rate = 0
		_fired = false

	# Support original 4 arrow keys + Seat 0 gamepad right stick!
	var r_stick := SeatInput.get_seat_aim_vec(0)
	var up_shot := Input.is_key_pressed(KEY_UP) or r_stick.y < -0.55
	var down_shot := Input.is_key_pressed(KEY_DOWN) or r_stick.y > 0.55
	var left_shot := Input.is_key_pressed(KEY_LEFT) or r_stick.x < -0.55
	var right_shot := Input.is_key_pressed(KEY_RIGHT) or r_stick.x > 0.55

	# Crash-safe version of hero.cpp:84-132 (guards _bullet_count % 3 so simultaneous keys never crash!)
	if _fire_rate == 0:
		if up_shot:
			_spawn_2000_bullet(1, _frodo_box.end.x, _frodo_box.position.y + 20.0)
		if down_shot:
			_spawn_2000_bullet(2, _frodo_box.end.x, _frodo_box.position.y + 20.0)
		if left_shot:
			_spawn_2000_bullet(3, _frodo_box.position.x, _frodo_box.position.y + 20.0)
			_frodo_frame = 3
		if right_shot:
			_spawn_2000_bullet(4, _frodo_box.end.x, _frodo_box.position.y + 20.0)
			_frodo_frame = 0

	if _fired:
		_fire_rate += 1

	var jump_down := Input.is_key_pressed(KEY_SPACE) or SeatInput.is_seat_jump_held(0)
	if jump_down and not _in_air:
		_in_air = true

	# Exact hero.cpp:141-156 jump physics (including first-jump height quirk!)
	_frodo_box.position.y += 20.0
	if _in_air:
		if _jump <= 5:
			_frodo_box.position.y -= 40.0
		if _jump == 10:
			_in_air = false
			_jump = 0
		_jump += 1

	# --- 2. HeroCollideWithBarriers() (collision.cpp:49-69) ---
	if _frodo_box.end.x >= 630.0:
		_frodo_box.position.x -= 10.0
	if _frodo_box.end.x <= 100.0:
		_frodo_box.position.x += 10.0
	if _frodo_box.end.y >= 400.0:
		_frodo_box.position.y -= 20.0

	# Exact hero.cpp:41-45 constant-cycle / snap-right quirk!
	_frodo_frame += 1
	if _frodo_frame == 3 or _frodo_frame == 6:
		_frodo_frame = 0

	# --- 3. DrawEnemies() + EnemyDirection() + MonkeyUpDown() (enemies.cpp & collision.cpp) ---
	_new_guy += 1
	for m in _monkeys:
		if m["active"]:
			if m["new_move"]:
				if randi_range(1, 100) <= 10:
					m["new_move"] = false
					m["goal"].y = 150.0
			else:
				if m["box"].end.y >= 391.0:
					m["new_move"] = true

			# ChangeMonkeyDirection()
			m["goal"].x = 100.0 if int(m["init_id"]) == 0 else 630.0

			# EnemyDirection()
			var spd: float = m["speed"]
			if m["loc"].x < m["goal"].x:
				m["init_id"] = 5
				m["loc"].x += spd
				m["box"].position.x += spd
			elif m["loc"].x > m["goal"].x:
				m["init_id"] = 0
				m["loc"].x -= spd
				m["box"].position.x -= spd

			if m["loc"].y > m["goal"].y:
				m["loc"].y -= spd
				m["box"].position.y -= spd
			elif m["loc"].y < m["goal"].y:
				m["loc"].y += spd
				m["box"].position.y += spd

			# MonkeyUpDown()
			if m["box"].end.y <= 150.0:
				m["goal"].y = 700.0
				m["box"].position.y += spd
			elif m["box"].end.y >= 400.0:
				m["box"].position.y -= spd

			m["count"] = int(m["count"]) + 1
			if int(m["count"]) > 4:
				m["count"] = 0
		elif _new_guy >= 25:
			m["active"] = true
			var rx := float(randi_range(1, 500))
			m["box"] = Rect2(rx, 300.0, 81.0, 91.0)
			m["goal"] = Vector2(320.0, 700.0)
			m["loc"] = Vector2(81.0 + rx, 400.0)
			_new_guy = 0

	# --- 4. DrawBullets() (hero.cpp:159-197 — 50 px/tick!) ---
	for b in _bullets:
		match int(b["dir"]):
			1: b["box"].position.y -= 50.0
			2: b["box"].position.y += 50.0
			3: b["box"].position.x -= 50.0
			4: b["box"].position.x += 50.0

	# --- 5. BulletCollideWithMonkey() (collision.cpp:71-102 — exact strict-interior check!) ---
	for b in _bullets:
		if int(b["dir"]) == 0:
			continue
		var br: Rect2 = b["box"]
		for j in range(_monkeys.size()):
			var m := _monkeys[j]
			if not m["active"]:
				continue
			var mr: Rect2 = m["box"]
			if br.position.y > mr.position.y and br.end.y < mr.end.y:
				if br.end.x > mr.position.x and br.position.x > mr.position.x and br.end.x < mr.end.x and br.position.x < mr.end.x:
					_dead_monkeys[j]["box"] = Rect2(mr.position.x, mr.position.y, 55, 90)
					# Exact collision.cpp:87-90 off-by-one (0 left, 7 right)!
					_dead_monkeys[j]["count"] = 0 if int(m["init_id"]) == 0 else 7
					_dead_monkeys[j]["active"] = true
					b["dir"] = 0
					b["box"] = Rect2(0, 0, 8, 8)
					m["active"] = false
					m["box"] = Rect2(0, 0, 81, 91)
					_kills += 1
					AudioEngine.play_monkey_die(true)

	# --- 6. MonkeyHitFrodo() (collision.cpp:104-143 — exact one-sided left-edge check!) ---
	if _hit_delay == 0:
		for m in _monkeys:
			if not m["active"]:
				continue
			var mr: Rect2 = m["box"]
			if mr.end.x > _frodo_box.position.x and mr.position.x < _frodo_box.position.x:
				if (mr.position.y > _frodo_box.position.y and mr.position.y < _frodo_box.end.y) or (mr.end.y < _frodo_box.end.y and mr.end.y > _frodo_box.position.y):
					AudioEngine.play_hero_hit(true)
					_hit_delay += 1
					_health -= 10
					if _health <= 0:
						_health = 100
						_lives -= 1
						if _lives <= 0:
							_mode = 6
							_wait_timer = 1.8
					break
	else:
		_hit_delay += 1
		if _hit_delay == 20:
			_hit_delay = 0

	# --- 7. DrawDeadMonkeys() (enemies.cpp:113-128) ---
	for dm in _dead_monkeys:
		if dm["active"]:
			dm["count"] = int(dm["count"]) + 1
			if int(dm["count"]) == 6 or int(dm["count"]) == 12:
				dm["count"] = 0
				dm["active"] = false

	# --- 8. Level() (init.cpp:225-236) ---
	if _kills == _kills_rem:
		_level += 1
		for m in _monkeys:
			m["speed"] += 10.0
		_kills_rem += 30 + randi_range(0, 20)


func _spawn_2000_bullet(dir: int, bx: float, by: float) -> void:
	var idx := _bullet_count % 3 # Crash-safe wrap!
	_bullets[idx]["dir"] = dir
	_bullets[idx]["box"] = Rect2(bx, by, 8, 8)
	_bullet_count = (_bullet_count + 1) % 3
	_fired = true
	AudioEngine.play_wav("pistolshot", 1.0, 1.0, -2.0)


func _draw() -> void:
	# Authentic Windows 98 Teal Desktop + classic blue titlebar!
	draw_rect(Rect2(0, 0, 960, 540), Color(0.0, 0.5, 0.5))
	draw_rect(Rect2(OFFSET - Vector2(4, 28), Vector2(648, 512)), Color(0.75, 0.75, 0.75))
	draw_rect(Rect2(OFFSET - Vector2(2, 26), Vector2(644, 24)), Color(0.0, 0.0, 0.52))
	var fnt := ThemeDB.fallback_font
	draw_string(fnt, OFFSET + Vector2(6, -9), "DP Game Workshop — Frodo.exe (July 28, 2000 · 100% OG Logic · 20 FPS)  [ESC/BACK = Exit]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)

	var screen_rect := Rect2(OFFSET, Vector2(640, 480))
	match _mode:
		0:
			draw_texture_rect(_tex_title, screen_rect, false)
		1:
			draw_texture_rect(_tex_menu, screen_rect, false)
			# Subtle highlight box for keyboard/gamepad selection on menu.bmp buttons (left-to-right order)!
			var rects := [
				Rect2(15, 437, 141, 37),  # 0: CONTROLS
				Rect2(172, 397, 207, 79), # 1: START
				Rect2(389, 397, 117, 79), # 2: EXIT
				Rect2(516, 397, 117, 79), # 3: CREDITS
			]
			var sel: Rect2 = rects[_menu_cursor]
			draw_rect(Rect2(OFFSET + sel.position, sel.size), Color(0.0, 1.0, 1.0, 0.9), false, 3.0)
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
			draw_texture_rect_region(_tex_frodo, Rect2(OFFSET + _frodo_box.position, Vector2(72, 71)), Rect2(0, _frodo_frame * 71, 72, 71))
			# Draw Monkeys
			for m in _monkeys:
				if m["active"]:
					var idx := int(m["init_id"]) + int(m["count"])
					draw_texture_rect_region(_tex_monkey, Rect2(OFFSET + m["box"].position, Vector2(81, 92)), Rect2(0, idx * 92, 81, 92))
			# Draw Dead Monkeys
			for dm in _dead_monkeys:
				if dm["active"]:
					draw_texture_rect_region(_tex_mdeath, Rect2(OFFSET + dm["box"].position, Vector2(55, 91)), Rect2(0, int(dm["count"]) * 91, 55, 91))
			# Draw Bullets
			for b in _bullets:
				if int(b["dir"]) != 0:
					draw_texture_rect(_tex_bullet, Rect2(OFFSET + b["box"].position, Vector2(8, 8)), false)
			# Exact init.cpp:210-223 black bottom HUD bar!
			draw_rect(Rect2(OFFSET + Vector2(0, 400), Vector2(640, 80)), Color.BLACK)
			draw_string(fnt, OFFSET + Vector2(30, 418), "Health", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.RED)
			draw_string(fnt, OFFSET + Vector2(30, 438), str(_health), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.RED)
			draw_string(fnt, OFFSET + Vector2(90, 418), "Lives", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.25, 0.55, 1.0))
			draw_string(fnt, OFFSET + Vector2(90, 438), str(_lives), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.25, 0.55, 1.0))
			draw_string(fnt, OFFSET + Vector2(304, 418), "LEVEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.CYAN)
			draw_string(fnt, OFFSET + Vector2(320, 438), str(_level), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.CYAN)
			draw_string(fnt, OFFSET + Vector2(490, 418), "Kills", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.YELLOW)
			draw_string(fnt, OFFSET + Vector2(490, 438), str(_kills), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.YELLOW)
			draw_string(fnt, OFFSET + Vector2(530, 418), "Kills Remaining", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.GREEN)
			draw_string(fnt, OFFSET + Vector2(530, 438), str(maxi(0, _kills_rem - _kills)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.GREEN)

	# Clear Historical Original Archive Plaque outside the 640x480 Win98 frame!
	draw_rect(Rect2(0, 514, 960, 26), Color(0.06, 0.05, 0.11, 0.96))
	draw_line(Vector2(0, 514), Vector2(960, 514), Color(0.85, 0.65, 1.0), 2.0)
	draw_string(fnt, Vector2(0, 531), ARCHIVE_PLAQUE_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 960, 12, Color(0.95, 0.85, 1.0))


func get_archive_plaque_text() -> String:
	return ARCHIVE_PLAQUE_TEXT


func get_museum_mode() -> int:
	return _mode


func get_steps_executed() -> int:
	return _steps_executed
