extends CharacterBody2D

## FINAL BOSS: KING BANANALATOR — Ruler of Planet Simia-9!
## Built directly from the spotless July 2000 flexing & roaring apes (boss_flex.png / boss_roar.png).
## 3-Phase low-gravity Space Banana Citadel battle:
##   Phase 1 (100%-66%): Low-G Leap Slams + 3-Banana Spread
##   Phase 2 (66%-33%):  Roar Minion Summon + 5-Banana Barrage
##   Phase 3 (<33%):     ENRAGED Hyper-Slams + Sweeping Orbital Banana Beam!

signal boss_hp_changed(hp: float, max_hp: float, phase: int)
signal boss_defeated(pos: Vector2)
signal summon_minions(pos: Vector2)

const MAX_HP := 950.0
var hp: float = MAX_HP
var phase: int = 1
var counter_hits: int = 0
var arena_width: float = 1280.0
var gravity_scale: float = 0.62

var _state: String = "stalk" # stalk, leap, roar, recoil, beam_windup, beam_fire, dead
var _state_timer: float = 1.6
var _flash_timer: float = 0.0
var _beam_angle: float = PI
var _beam_target_angle: float = PI
var _was_on_floor: bool = false
var _death_timer: float = 0.0
var _rng: RandomNumberGenerator

var _sprite: Sprite2D
var _tex_flex: Texture2D
var _tex_roar: Texture2D
var _shader_mat: ShaderMaterial
var _hurt_area: Area2D
var _banana_script := preload("res://scripts/entities/banana_projectile.gd")


func _ready() -> void:
	_rng = GameData.make_entity_rng(3003)
	add_to_group("enemies")
	add_to_group("boss")
	collision_layer = 4
	collision_mask = 1
	z_index = 21

	_tex_flex = load("res://assets/sprites/boss_flex.png")
	_tex_roar = load("res://assets/sprites/boss_roar.png")

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(115, 195)
	col.shape = rect
	col.position = Vector2(0, 6)
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = _tex_flex
	_sprite.scale = Vector2(0.84, 0.84)
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = load("res://assets/shaders/hit_flash.gdshader")
	_sprite.material = _shader_mat
	add_child(_sprite)

	_hurt_area = Area2D.new()
	_hurt_area.collision_layer = 0
	_hurt_area.collision_mask = 2
	var hcol := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(110, 185)
	hcol.shape = hrect
	_hurt_area.add_child(hcol)
	add_child(_hurt_area)

	boss_hp_changed.emit(hp, MAX_HP, phase)


func _physics_process(delta: float) -> void:
	_flash_timer = maxf(0.0, _flash_timer - delta)
	var flashing := GameData.hit_flash and _flash_timer > 0.0
	_shader_mat.set_shader_parameter("flash_amount", 1.0 if flashing else 0.0)

	if _state == "dead":
		_death_timer -= delta
		_sprite.position = Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-8, 8))
		if _rng.randf() < 0.35:
			Juice.spawn_brain_splatter(get_parent(), global_position + Vector2(_rng.randf_range(-65, 65), _rng.randf_range(-85, 45)))
			AudioEngine.play_synth("explosion", 0.7, 1.3, -8.0)
		if _death_timer <= 0.0:
			Juice.spawn_shockwave(get_parent(), global_position, 320.0, Color(0.25, 1.0, 0.2))
			Juice.spawn_burst(get_parent(), global_position, Color(0.25, 1.0, 0.2), 45, 460.0, 260.0, 9.0)
			Juice.spawn_burst(get_parent(), global_position, Color(0.4, 0.8, 1.0), 35, 360.0, -180.0, 8.0)
			Juice.add_shake(1.0)
			AudioEngine.play_monkey_die(false)
			AudioEngine.play_synth("explosion", 0.55, 0.65, 0.0)
			boss_defeated.emit(global_position)
			queue_free()
		return

	var player: Node2D = _find_nearest_living_player()
	_state_timer -= delta

	match _state:
		"stalk":
			_sprite.texture = _tex_flex
			if player != null:
				var dx: float = player.global_position.x - global_position.x
				var spd := 120.0 + phase * 45.0
				velocity.x = lerpf(velocity.x, signf(dx) * spd, delta * 4.0)
			if _state_timer <= 0.0:
				_pick_next_attack(player)

		"leap":
			_sprite.texture = _tex_roar
			if is_on_floor() and not _was_on_floor:
				# SLAM SHOCKWAVE!
				Juice.add_shake(0.65)
				Juice.spawn_shockwave(get_parent(), global_position + Vector2(0, 92), 230.0, Color(1.0, 0.35, 0.85))
				AudioEngine.play_synth("explosion", 0.75, 0.9, -2.0)
				for p_node in get_tree().get_nodes_in_group("player"):
					if p_node is Node2D and is_instance_valid(p_node) and not bool(p_node.get("is_downed")) and p_node.has_method("take_damage"):
						if absf(p_node.global_position.x - global_position.x) < 235.0 and p_node.global_position.y > 320.0:
							var push_dir := signf(p_node.global_position.x - global_position.x)
							if push_dir == 0.0:
								push_dir = 1.0
							p_node.take_damage(16, Vector2(push_dir * 320.0, -260.0))
				_fire_banana_fan(3 if phase == 1 else 5)
				_state = "stalk"
				_state_timer = 1.45 if phase < 3 else 0.9
			elif _state_timer <= 0.0 and is_on_floor():
				_state = "stalk"
				_state_timer = 1.0

		"roar":
			_sprite.texture = _tex_roar
			velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
			_sprite.scale = Vector2(0.84 + sin(_state_timer * 24.0) * 0.06, 0.84 - sin(_state_timer * 24.0) * 0.04)
			if _state_timer <= 0.0:
				_sprite.scale = Vector2(0.84, 0.84)
				_state = "stalk"
				_state_timer = 1.1

		"recoil":
			_sprite.texture = _tex_roar
			velocity.x = lerpf(velocity.x, 0.0, delta * 9.0)
			if _state_timer <= 0.0:
				_state = "stalk"
				_state_timer = 1.0

		"beam_windup":
			_sprite.texture = _tex_roar
			velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
			if player != null:
				_beam_target_angle = (player.global_position - (global_position + Vector2(0, -48))).angle()
				_beam_angle = lerp_angle(_beam_angle, _beam_target_angle, delta * 5.0)
			if _state_timer <= 0.0:
				_state = "beam_fire"
				_state_timer = 1.05
				AudioEngine.play_synth("laser", 0.45, 0.55, -1.0)
				Juice.add_shake(0.5)

		"beam_fire":
			_sprite.texture = _tex_roar
			velocity.x = 0.0
			if player != null:
				_beam_angle = lerp_angle(_beam_angle, (player.global_position - (global_position + Vector2(0, -48))).angle(), delta * 1.45)
			var origin := global_position + Vector2(0, -48)
			var bdir := Vector2.from_angle(_beam_angle)
			for p_node in get_tree().get_nodes_in_group("player"):
				if p_node is Node2D and is_instance_valid(p_node) and not bool(p_node.get("is_downed")) and p_node.has_method("take_damage"):
					var rel: Vector2 = p_node.global_position - origin
					var proj := rel.dot(bdir)
					if proj > 20.0 and proj < 900.0:
						var closest := origin + bdir * proj
						if p_node.global_position.distance_to(closest) < 30.0:
							p_node.take_damage(14, bdir * 260.0)
			if _state_timer <= 0.0:
				_state = "stalk"
				_state_timer = 1.15

	velocity.y += 1020.0 * gravity_scale * delta
	_was_on_floor = is_on_floor()
	move_and_slide()
	global_position.x = clampf(global_position.x, 110.0, arena_width - 110.0)

	# Contact hurtbox
	for body in _hurt_area.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			var push_dir := signf(body.global_position.x - global_position.x)
			if push_dir == 0.0:
				push_dir = 1.0
			body.take_damage(18, Vector2(push_dir * 320.0, -240.0))

	queue_redraw()


func _draw() -> void:
	if _state == "beam_windup":
		var origin := Vector2(0, -48)
		var end_pt := origin + Vector2.from_angle(_beam_angle) * 900.0
		draw_line(origin, end_pt, Color(1.0, 0.2, 0.3, 0.55), 4.0, true)
		draw_circle(origin, 18.0 + sin(_state_timer * 30.0) * 6.0, Color(1.0, 0.9, 0.2, 0.8))
	elif _state == "beam_fire":
		var origin := Vector2(0, -48)
		var end_pt := origin + Vector2.from_angle(_beam_angle) * 900.0
		draw_line(origin, end_pt, Color(1.0, 0.9, 0.1, 0.45), 34.0, true)
		draw_line(origin, end_pt, Color(1.0, 0.2, 0.8, 0.9), 16.0, true)
		draw_line(origin, end_pt, Color.WHITE, 6.0, true)
	elif _state == "leap" and not is_on_floor():
		var floor_dy := clampf(420.0 - global_position.y, 40.0, 320.0)
		var warn_col := Color(1.0, 0.35, 0.85, 0.82)
		draw_line(Vector2(-235.0, floor_dy), Vector2(235.0, floor_dy), Color("171124"), 7.0)
		draw_line(Vector2(-235.0, floor_dy), Vector2(235.0, floor_dy), warn_col, 3.0)
		for sx in [-235.0, 235.0]:
			draw_line(Vector2(sx, floor_dy - 14.0), Vector2(sx, floor_dy + 4.0), warn_col, 3.5)
	elif _state == "recoil":
		var cx := clampf(global_position.x, 110.0, arena_width - 110.0) - global_position.x
		var frame := Rect2(cx - 96.0, -148.0, 192.0, 32.0)
		draw_rect(frame, Color("171124"))
		draw_rect(frame, Color(0.0, 0.96, 1.0), false, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(frame.position.x, -128.0), "CROWN STAGGERED!", HORIZONTAL_ALIGNMENT_CENTER, frame.size.x, 14, Color.WHITE)
		draw_rect(Rect2(cx - 90.0, -124.0, 180.0 * clampf(_state_timer / 0.7, 0.0, 1.0), 5.0), Color(0.0, 0.96, 1.0))
	elif _state == "roar":
		var roar_col := Color(1.0, 0.85, 0.15, 0.65)
		if GameData.controls.reduced:
			draw_arc(Vector2(0, -48), 72.0, -PI * 0.85, -PI * 0.15, 20, roar_col, 3.5)
		else:
			for r_idx in range(2):
				var rad := fposmod((0.95 - _state_timer) * 140.0 + float(r_idx) * 48.0, 96.0) + 34.0
				draw_arc(Vector2(0, -48), rad, -PI * 0.88, -PI * 0.12, 20, roar_col, 3.5)


func _find_nearest_living_player() -> Node2D:
	var best: Node2D = null
	var best_d := 99999.0
	for n in get_tree().get_nodes_in_group("player"):
		if n is Node2D and is_instance_valid(n) and not bool(n.get("is_downed")):
			var d := global_position.distance_to(n.global_position)
			if d < best_d:
				best_d = d
				best = n
	return best


func _pick_next_attack(player: Node) -> void:
	var roll := _rng.randf()
	if phase >= 3 and roll < 0.4:
		_state = "beam_windup"
		_state_timer = 0.72
		AudioEngine.play_synth("boss_roar", 1.1, 1.25, -4.0)
	elif phase >= 2 and roll < 0.68:
		_state = "roar"
		_state_timer = 0.95
		AudioEngine.play_synth("boss_roar", 0.85, 1.0, -2.0)
		Juice.add_shake(0.35)
		_fire_banana_fan(5)
		summon_minions.emit(global_position)
	else:
		_state = "leap"
		_state_timer = 2.0
		var target_x: float = (player as Node2D).global_position.x if player != null else arena_width * 0.5
		velocity.x = clampf((target_x - global_position.x) * 1.15, -460.0, 460.0)
		velocity.y = -580.0
		AudioEngine.play_synth("dash", 0.55, 0.7, -3.0)


func _fire_banana_fan(count: int) -> void:
	var player := _find_nearest_living_player()
	var base_dir := Vector2.LEFT
	if player != null:
		var rel: Vector2 = player.global_position - global_position
		base_dir = rel.normalized() if rel.length_squared() > 0.0001 else Vector2.LEFT
	for i in range(count):
		var spread := lerpf(-0.55, 0.55, float(i) / maxf(1.0, float(count - 1)))
		var dir := base_dir.rotated(spread)
		var b := Area2D.new()
		b.set_script(_banana_script)
		b.global_position = global_position + Vector2(0, -35)
		b.set("velocity", dir * 360.0 + Vector2(0, -110.0))
		b.set("fall_gravity", 240.0)
		get_parent().add_child(b)


func take_damage(amount: float, _knock: Vector2 = Vector2.ZERO, weapon_id: String = "") -> void:
	if _state == "dead":
		return
	if weapon_id == "banana_parry":
		amount += 25.0
		counter_hits += 1
		AudioEngine.play_synth("unlock", 0.95, 1.05, -2.0)
		Juice.spawn_shockwave(get_parent(), global_position, 190.0, Color(0.0, 0.96, 1.0))
		Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -115), "CROWN CRACKED!", Color(0.0, 0.96, 1.0), 22)
		if _state in ["beam_windup", "stalk"]:
			_state = "recoil"
			_state_timer = 0.7
	hp = maxf(0.0, hp - amount)
	_flash_timer = 0.08
	Juice.spawn_floating_text(get_parent(), global_position + Vector2(_rng.randf_range(-40, 40), -100), "%d" % int(amount), Color(1.0, 0.92, 0.2), 16)

	var new_phase := 1
	if hp <= MAX_HP * 0.33:
		new_phase = 3
	elif hp <= MAX_HP * 0.66:
		new_phase = 2

	if new_phase > phase:
		phase = new_phase
		AudioEngine.play_synth("boss_roar", 0.75, 0.9, 0.0)
		Juice.add_shake(0.7)
		Juice.hitstop(0.09, 0.05)
		var pcol := Color(1.0, 0.75, 0.2) if phase == 2 else Color(1.0, 0.25, 0.6)
		_shader_mat.set_shader_parameter("tint_color", pcol)
		_shader_mat.set_shader_parameter("outline_glow", 0.8)
		_shader_mat.set_shader_parameter("glow_color", pcol)
		Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -135), "PHASE %d: ENRAGED!" % phase, pcol, 24)
		summon_minions.emit.call_deferred(global_position)

	boss_hp_changed.emit(hp, MAX_HP, phase)

	if hp <= 0.0:
		_state = "dead"
		_death_timer = 1.9
		velocity = Vector2.ZERO
		GameData.add_kill(5000)
		Juice.hitstop(0.14, 0.06)
		Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -135), "KING BANANALATOR DEFEATED!", Color(0.25, 1.0, 0.3), 26)
