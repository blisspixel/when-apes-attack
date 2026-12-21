extends Area2D

## Player projectile supporting Pistol, Shotgun pellets, Minigun tracers,
## wall/floor Ricochet upgrade, banana deflection, and Bananalator core hits!

var direction: Vector2 = Vector2.RIGHT
var speed: float = 900.0
var damage: float = 15.0
var bullet_color: Color = Color(1.0, 0.92, 0.2)
var weapon_id: String = "pistol"
var max_range: float = 650.0
var knockback: float = 140.0
var bounces_left: int = 0
var owner_player_id: int = -1

var _traveled: float = 0.0
var _prev_pos: Vector2 = Vector2.ZERO
var _trail: Array[Vector2] = []
var _consumed: bool = false


func _ready() -> void:
	collision_layer = 8 # layer 4: player_bullets
	collision_mask = 1 | 4 | 16 | 64 # world, enemies, enemy_bullets, props
	z_index = 35
	_prev_pos = global_position

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.5 if weapon_id != "shotgun" else 5.5
	shape.shape = circle
	add_child(shape)

	# Authentic 2000 bullet.png core sprite tinted with weapon glow!
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/bullet.png")
	spr.modulate = bullet_color
	spr.scale = Vector2(1.3, 1.3) if weapon_id == "pistol" else Vector2(1.15, 1.15)
	add_child(spr)

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	var step := direction * speed * delta
	_prev_pos = global_position
	global_position += step
	_traveled += step.length()

	_trail.push_front(global_position)
	if _trail.size() > 6:
		_trail.pop_back()
	queue_redraw()

	if _traveled >= max_range:
		queue_free()


func _draw() -> void:
	if _trail.size() >= 2:
		for i in range(_trail.size() - 1):
			var a := 1.0 - float(i) / float(_trail.size())
			var p1 := to_local(_trail[i])
			var p2 := to_local(_trail[i + 1])
			draw_line(p1, p2, Color(bullet_color.r, bullet_color.g, bullet_color.b, a * 0.75), 5.0 * a, true)
	draw_circle(Vector2.ZERO, 5.0, Color(1.0, 1.0, 1.0, 0.85))


func _on_body_entered(body: Node) -> void:
	if _consumed:
		return
	if body.has_method("take_damage"):
		_consumed = true
		if owner_player_id >= 0 and body.has_method("set_last_attacker"):
			body.set_last_attacker(owner_player_id)
		body.take_damage(damage, direction * knockback, weapon_id)
		Juice.spawn_burst(get_parent(), global_position, bullet_color, 6, 150.0, 200.0, 3.5)
		queue_free()
		return

	# Hit world geometry (wall / platform / floor)
	if bounces_left > 0:
		bounces_left -= 1
		# Estimate reflection axis from movement direction
		if absf(direction.y) > absf(direction.x) * 0.55:
			direction.y = -direction.y
		else:
			direction.x = -direction.x
		global_position = _prev_pos + direction * 4.0
		Juice.spawn_burst(get_parent(), global_position, Color.WHITE, 5, 130.0, 100.0, 3.0)
		AudioEngine.play_synth("punch", 1.5, 1.8, -14.0)
	else:
		_consumed = true
		Juice.spawn_burst(get_parent(), global_position, bullet_color, 5, 120.0, 260.0, 3.0)
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _consumed:
		return
	if area.has_method("take_damage"):
		_consumed = true
		area.take_damage(damage, direction * knockback, weapon_id)
		Juice.spawn_burst(get_parent(), global_position, bullet_color, 8, 180.0, 200.0, 4.0)
		queue_free()
	elif area.has_method("deflect_by_player"):
		_consumed = true
		if owner_player_id >= 0 and area.has_method("set_last_attacker"):
			area.set_last_attacker(owner_player_id)
		area.deflect_by_player(direction)
		queue_free()
