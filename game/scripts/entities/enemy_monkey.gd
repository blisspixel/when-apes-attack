extends CharacterBody2D

## Alien Monkey Enemies built directly from Russ Malloy's July 2000 monkey.png!
## Variants:
##   - "runner": Classic erratic alien sprinter & sky-leaper
##   - "cyber":  Armored neon-purple Cyber Ape with higher HP & aggressive leaps
##   - "bomber": Fiery crimson/gold Banana Bomber that lobs deflectable exploding bananas

signal enemy_killed(pos: Vector2, kind: String)

const BOMBER_WINDUP := 0.42

var kind: String = "runner"
var stage_width: float = 2240.0
var gravity_scale: float = 1.0
var ground_y: float = 420.0

var max_hp: float = 32.0
var hp: float = 32.0
var move_speed: float = 175.0
var contact_damage: int = 12
var score_value: int = 100
var facing_right: bool = false

var _anim_frame: int = 0
var _anim_timer: float = 0.0
var _jump_timer: float = 1.4
var _attack_timer: float = 1.8
var _flash_timer: float = 0.0
var _stun_timer: float = 0.0
var _windup_timer: float = 0.0
var _windup_target: Vector2 = Vector2.ZERO
var _last_attacker_id: int = -1
var _rng: RandomNumberGenerator

var _sprite: Sprite2D
var _shader_mat: ShaderMaterial
var _hurt_area: Area2D
var _death_fx_script := preload("res://scripts/vfx/monkey_death_fx.gd")
var _banana_script := preload("res://scripts/entities/banana_projectile.gd")
var _pickup_script := preload("res://scripts/entities/pickup.gd")


func _ready() -> void:
	_rng = GameData.make_entity_rng(1001)
	add_to_group("enemies")
	collision_layer = 4 # enemies
	collision_mask = 1 # world
	z_index = 18

	var tint := Color.WHITE
	match kind:
		"runner":
			max_hp = 30.0
			move_speed = _rng.randf_range(175.0, 225.0)
			contact_damage = 12
			score_value = 100
			tint = Color.WHITE
		"cyber":
			max_hp = 68.0
			move_speed = _rng.randf_range(195.0, 240.0)
			contact_damage = 16
			score_value = 180
			tint = Color(0.62, 0.55, 1.35)
		"bomber":
			max_hp = 46.0
			move_speed = _rng.randf_range(145.0, 175.0)
			contact_damage = 14
			score_value = 150
			tint = Color(1.4, 0.65, 0.45)
	hp = max_hp

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 74)
	col.shape = rect
	col.position = Vector2(0, 4)
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/monkey.png")
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(0, 0, 81, 92)
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = load("res://assets/shaders/hit_flash.gdshader")
	_shader_mat.set_shader_parameter("tint_color", tint)
	_sprite.material = _shader_mat
	add_child(_sprite)

	# Contact hitbox against Frodo
	_hurt_area = Area2D.new()
	_hurt_area.collision_layer = 0
	_hurt_area.collision_mask = 2 # player
	var hcol := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(46, 72)
	hcol.shape = hrect
	_hurt_area.add_child(hcol)
	add_child(_hurt_area)

	_jump_timer = _rng.randf_range(0.8, 2.2)
	_attack_timer = _rng.randf_range(1.2, 2.4)


func _physics_process(delta: float) -> void:
	_flash_timer = maxf(0.0, _flash_timer - delta)
	_stun_timer = maxf(0.0, _stun_timer - delta)
	var flashing := GameData.hit_flash and _flash_timer > 0.0
	_shader_mat.set_shader_parameter("flash_amount", 1.0 if flashing else 0.0)

	var player: Node2D = null
	var best_d := 99999.0
	for n in get_tree().get_nodes_in_group("player"):
		if n is Node2D and not n.get("is_downed"):
			var d := global_position.distance_to(n.global_position)
			if d < best_d:
				best_d = d
				player = n
	if _stun_timer <= 0.0 and player != null:
		var dx: float = player.global_position.x - global_position.x
		var dist: float = absf(dx)
		facing_right = dx >= 0.0

		if kind == "bomber":
			if _windup_timer > 0.0:
				velocity.x = lerpf(velocity.x, 0.0, delta * 12.0)
				_windup_timer = maxf(0.0, _windup_timer - delta)
				if _windup_timer <= 0.0:
					_throw_banana(_windup_target)
					_attack_timer = _rng.randf_range(1.9, 2.9)
			else:
				# Bomber keeps mid-range and telegraphs before lobbing exploding bananas!
				if dist > 320.0:
					velocity.x = lerpf(velocity.x, signf(dx) * move_speed, delta * 6.0)
				elif dist < 170.0:
					velocity.x = lerpf(velocity.x, -signf(dx) * move_speed * 0.85, delta * 6.0)
				else:
					velocity.x = lerpf(velocity.x, 0.0, delta * 6.0)

				_attack_timer -= delta
				if _attack_timer <= 0.0 and dist < 560.0:
					_windup_timer = BOMBER_WINDUP
					_windup_target = player.global_position
		else:
			velocity.x = lerpf(velocity.x, signf(dx) * move_speed, delta * 7.5)

		# Signature erratic alien ape leap (homage to 2000 MonkeyUpDown!)
		_jump_timer -= delta
		if _jump_timer <= 0.0 and is_on_floor():
			var jump_v := -520.0 if kind == "cyber" else -460.0
			velocity.y = jump_v * sqrt(gravity_scale)
			_jump_timer = _rng.randf_range(1.1, 2.5)
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 4.5)

	velocity.y += 1100.0 * gravity_scale * delta
	move_and_slide()
	global_position.x = clampf(global_position.x, 32.0, stage_width - 32.0)

	# Contact damage check against Frodo
	for body in _hurt_area.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			var push_dir := signf(body.global_position.x - global_position.x)
			if push_dir == 0.0:
				push_dir = 1.0
			body.take_damage(contact_damage, Vector2(push_dir * 240.0, -180.0))

	# Walk cycle animation (0..4 left, 5..9 right)
	_anim_timer += delta * (1.2 if absf(velocity.x) > 40.0 else 0.5)
	if _anim_timer >= 0.085:
		_anim_timer = 0.0
		_anim_frame = (_anim_frame + 1) % 5
	var sheet_idx := _anim_frame + (5 if facing_right else 0)
	_sprite.region_rect = Rect2(0, sheet_idx * 92, 81, 92)
	queue_redraw()


func _draw() -> void:
	if kind == "cyber":
		var dir := 1.0 if facing_right else -1.0
		var visor := Rect2(8.0 if facing_right else -26.0, -28.0, 18.0, 8.0)
		draw_rect(visor, Color("171124"))
		draw_rect(Rect2(visor.position + Vector2(2, 2), visor.size - Vector2(4, 4)), Color("00f5ff"))
		var plug := Vector2(-dir * 22.0, 2.0)
		draw_rect(Rect2(plug - Vector2(6, 7), Vector2(12, 14)), Color("171124"))
		draw_rect(Rect2(plug - Vector2(4, 5), Vector2(8, 10)), Color("ffbf26"))
	elif kind == "bomber" and _windup_timer > 0.0:
		var dir := 1.0 if facing_right else -1.0
		var hand := Vector2(dir * 14.0, -56.0)
		draw_circle(hand, 12.0, Color(1.0, 0.88, 0.15, 0.35))
		draw_arc(hand, 12.0, 0.0, TAU, 16, Color(1.0, 0.85, 0.1), 2.5)
		draw_arc(hand, 7.0, -0.5, PI * 0.85, 10, Color(1.0, 0.94, 0.2), 3.5)
	# Clean mini health bar once damaged
	if hp < max_hp:
		var bw := 42.0
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		draw_rect(Rect2(-bw * 0.5, -52, bw, 5), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(-bw * 0.5 + 1, -51, (bw - 2) * ratio, 3), Color(0.25, 1.0, 0.25))


func _throw_banana(target_pos: Vector2) -> void:
	var b := Area2D.new()
	b.set_script(_banana_script)
	b.global_position = global_position + Vector2(0, -18)
	var dx := target_pos.x - global_position.x
	var vx := clampf(dx * 1.1, -380.0, 380.0)
	b.set("velocity", Vector2(vx, -280.0))
	get_parent().add_child(b)
	AudioEngine.play_synth("dash", 1.4, 1.7, -12.0)


func set_last_attacker(pid: int) -> void:
	_last_attacker_id = pid


func take_damage(amount: float, knock: Vector2 = Vector2.ZERO, weapon_id: String = "") -> void:
	if hp <= 0.0:
		return
	if kind == "cyber":
		var facing_dir := 1.0 if facing_right else -1.0
		if absf(knock.x) > 1.0 and signf(knock.x) == facing_dir:
			amount *= 1.35
			Juice.spawn_burst(get_parent(), global_position + Vector2(-facing_dir * 22.0, 0.0), Color(1.0, 0.85, 0.15), 6, 150.0, 120.0, 3.5)
	hp -= amount
	_flash_timer = 0.11
	_stun_timer = 0.12
	velocity += knock
	if weapon_id == "shotgun" or weapon_id == "dash":
		velocity.y = minf(velocity.y, -140.0)
	Juice.spawn_floating_text(get_parent(), global_position + Vector2(_rng.randf_range(-10, 10), -40), "%d" % int(amount), Color.WHITE, 13)

	if hp <= 0.0:
		_die(knock.x)


func _die(knock_x: float) -> void:
	var parent_node := get_parent()
	AudioEngine.play_monkey_die(false)

	# Spawn authentic 2000 green-brain-explosion + ghostly-blue-flame sprite sequence!
	var fx := Node2D.new()
	fx.set_script(_death_fx_script)
	fx.global_position = global_position
	fx.set("facing_right", facing_right)
	parent_node.add_child(fx)

	# Supercharged 2026 neon-green brain splatter & blue embers!
	Juice.spawn_brain_splatter(parent_node, global_position + Vector2(0, -16), signf(knock_x))
	Juice.add_shake(0.16)

	var gained := GameData.add_kill(score_value)
	var rank := GameData.get_style_rank()
	var label_col := Color(0.25, 1.0, 0.2) if GameData.combo < 6 else Color(1.0, 0.88, 0.1)
	Juice.spawn_floating_text(parent_node, global_position + Vector2(0, -52), "+%d" % gained, label_col, 16)
	if GameData.combo > 0 and GameData.combo % 5 == 0:
		Juice.spawn_floating_text(parent_node, global_position + Vector2(0, -76), "%d HIT! [%s]" % [GameData.combo, rank], Color(1.0, 0.25, 0.85), 18)

	# Reward airborne style kills with Jetpack refuel (killer first, else nearest living airborne player)!
	var refuel_target: Node2D = null
	var best_air_d := 99999.0
	for n in get_tree().get_nodes_in_group("player"):
		if n is CharacterBody2D and is_instance_valid(n) and not bool(n.get("is_downed")) and not (n as CharacterBody2D).is_on_floor():
			if _last_attacker_id >= 0 and int(n.get("player_id")) == _last_attacker_id:
				refuel_target = n
				break
			var d := global_position.distance_to(n.global_position)
			if d < best_air_d:
				best_air_d = d
				refuel_target = n
	if refuel_target != null and refuel_target.has_method("on_air_kill_refuel"):
		refuel_target.on_air_kill_refuel()

	# Optional upgrade: Explosive Green Brains!
	if GameData.has_upgrade("explosive_brains"):
		Juice.spawn_shockwave(parent_node, global_position, 115.0, Color(0.25, 1.0, 0.15))
		for other in get_tree().get_nodes_in_group("enemies"):
			if other != self and is_instance_valid(other) and other.global_position.distance_to(global_position) <= 120.0:
				if other.has_method("take_damage"):
					var rel: Vector2 = other.global_position - global_position
					var push_dir: Vector2 = rel.normalized() if rel.length_squared() > 0.0001 else Vector2(1.0 if facing_right else -1.0, 0.0)
					other.take_damage(26.0, push_dir * 220.0, "brain_boom")

	_drop_loot(parent_node)
	enemy_killed.emit(global_position, kind)
	queue_free()


func _drop_loot(parent_node: Node) -> void:
	# Always drop a Golden Banana (2 for Cyber/Bomber!)
	var b_count := 2 if kind != "runner" else 1
	for i in range(b_count):
		_spawn_pickup(parent_node, "banana", Vector2(_rng.randf_range(-110, 110), _rng.randf_range(-240, -160)))

	# Chance to drop Medkit (plays lost 2000 healthup.wav!) or Ammo crate
	var r := _rng.randf()
	var any_hurt := GameData.health < GameData.max_health * 0.75 or (GameData.coop_mode and GameData.p2_health < GameData.max_health * 0.75)
	if any_hurt and r < 0.24:
		_spawn_pickup(parent_node, "health", Vector2(_rng.randf_range(-80, 80), -230.0))
	elif r > 0.76:
		_spawn_pickup(parent_node, "ammo", Vector2(_rng.randf_range(-80, 80), -230.0))


func _spawn_pickup(parent_node: Node, p_kind: String, vel: Vector2) -> void:
	var p := Area2D.new()
	p.set_script(_pickup_script)
	p.global_position = global_position
	p.set("kind", p_kind)
	p.set("velocity", vel)
	p.set("ground_y", ground_y)
	parent_node.call_deferred("add_child", p)
