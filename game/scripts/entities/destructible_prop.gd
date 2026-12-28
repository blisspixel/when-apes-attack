extends Area2D

## Shootable world props:
##   - "core":   Bananalator 336 Power Core (Stage 4 objective!)
##   - "barrel": Explosive Banana Barrel (AoE blast that shreds nearby apes!)
##   - "sign":   The iconic "DOG POOP MAKES ME CRY" Easter-egg sign!

signal prop_destroyed(prop_kind: String, pos: Vector2)
signal lore_activated(lore_id: String)
signal socket_powered(pos: Vector2)

var prop_kind: String = "barrel" # core, barrel, sign, terminal, socket
var lore_id: String = ""
var max_hp: float = 40.0
var hp: float = 40.0
var label_text: String = ""
var show_socket_points := true
var _flash: float = 0.0
var _pulse: float = 0.0
var _socket_charge: float = 0.0
var _socket_hint_cd: float = 0.0
var _destroyed: bool = false
var _rng: RandomNumberGenerator
var _pickup_script := preload("res://scripts/entities/pickup.gd")


func _ready() -> void:
	_rng = GameData.make_entity_rng(2005)
	if prop_kind == "socket":
		add_to_group("power_sockets")
	else:
		add_to_group("damageable_props")
	collision_layer = 64 # props
	collision_mask = 2 if prop_kind == "terminal" else 0
	z_index = 14

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	match prop_kind:
		"core":
			max_hp = 110.0
			rect.size = Vector2(44, 54)
		"barrel":
			max_hp = 24.0
			rect.size = Vector2(32, 42)
		"sign":
			max_hp = 20.0
			rect.size = Vector2(78, 52)
		"terminal":
			max_hp = 10.0
			rect.size = Vector2(38, 48)
		"socket":
			max_hp = 9999.0
			rect.size = Vector2(54, 46)
	hp = max_hp
	col.shape = rect
	add_child(col)
	if prop_kind == "terminal":
		body_entered.connect(func(body: Node) -> void:
			if body.is_in_group("player") and not bool(body.get("is_downed")):
				_destroy()
		)


func _process(delta: float) -> void:
	_pulse += delta * 5.0
	_flash = maxf(0.0, _flash - delta)
	_socket_charge = maxf(0.0, _socket_charge - delta)
	_socket_hint_cd = maxf(0.0, _socket_hint_cd - delta)
	queue_redraw()


func _draw() -> void:
	var flashing := GameData.hit_flash and _flash > 0.0
	var flash_col := Color.WHITE if flashing else Color(0, 0, 0, 0)
	match prop_kind:
		"core":
			var glow := 0.5 + 0.5 * sin(_pulse)
			draw_circle(Vector2.ZERO, 34.0 + glow * 8.0, Color(0.0, 0.95, 1.0, 0.25))
			draw_rect(Rect2(-20, -26, 40, 52), Color(0.18, 0.2, 0.3))
			draw_rect(Rect2(-14, -20, 28, 40), Color.WHITE if flashing else Color(0.0, 0.95, 1.0))
			draw_rect(Rect2(-20, -26, 40, 52), Color.BLACK, false, 3.0)
			# HP bar
			var r := clampf(hp / max_hp, 0.0, 1.0)
			draw_rect(Rect2(-22, -38, 44, 6), Color.BLACK)
			draw_rect(Rect2(-21, -37, 42 * r, 4), Color(1.0, 0.85, 0.1))
		"barrel":
			var c := flash_col if flashing else Color(1.0, 0.28, 0.1)
			draw_rect(Rect2(-15, -20, 30, 40), c)
			draw_rect(Rect2(-15, -6, 30, 12), Color(1.0, 0.92, 0.15))
			draw_rect(Rect2(-15, -20, 30, 40), Color.BLACK, false, 2.5)
			if hp < max_hp:
				draw_line(Vector2(-11, -15), Vector2(10, 12), Color("171124"), 2.5)
				var spark_r := 3.5 if GameData.controls.reduced else 3.5 + 1.8 * sin(_pulse * 3.0)
				draw_circle(Vector2(0, -23), spark_r, Color(1.0, 0.85, 0.15))
		"sign":
			# Slanted wooden "DOG POOP MAKES ME CRY" sign from Bannaplant OutsideBOSS.bmp!
			draw_line(Vector2(0, 10), Vector2(18, 46), Color(0.75, 0.4, 0.18), 10.0)
			draw_set_transform(Vector2(-6, -6), -0.35, Vector2.ONE)
			draw_rect(Rect2(-42, -24, 84, 48), Color(1.0, 0.95, 0.5) if flashing else Color.WHITE)
			draw_rect(Rect2(-42, -24, 84, 48), Color.BLACK, false, 3.0)
			# Tiny poop icon on sign
			draw_circle(Vector2(24, 6), 8.0, Color(0.48, 0.28, 0.1))
			draw_circle(Vector2(24, -1), 5.5, Color(0.48, 0.28, 0.1))
		"terminal":
			# Glowing Simia-9 Lore Terminal!
			var glow := 0.5 + 0.5 * sin(_pulse * 1.4)
			draw_circle(Vector2(0, -6), 28.0 + glow * 6.0, Color(0.25, 1.0, 0.45, 0.22))
			draw_rect(Rect2(-16, -24, 32, 44), Color(0.12, 0.16, 0.25))
			draw_rect(Rect2(-12, -20, 24, 20), Color(0.2, 1.0, 0.45))
			draw_rect(Rect2(-16, -24, 32, 44), Color.BLACK, false, 2.5)
			draw_line(Vector2(-8, -14), Vector2(8, -14), Color(0.05, 0.2, 0.1), 2.5)
			draw_line(Vector2(-8, -8), Vector2(4, -8), Color(0.05, 0.2, 0.1), 2.5)
		"socket":
			var active := _socket_charge > 0.0
			var accent := Color(0.0, 0.96, 1.0) if active else Color(1.0, 0.86, 0.18)
			draw_line(Vector2(0, -90), Vector2(0, -24), Color("171124"), 7.0)
			draw_line(Vector2(0, -90), Vector2(0, -24), accent, 3.0)
			if active:
				draw_circle(Vector2.ZERO, 36.0 + sin(_pulse * 2.0) * 5.0, Color(0.0, 0.96, 1.0, 0.25))
			draw_rect(Rect2(-24, -22, 48, 44), Color(0.1, 0.13, 0.22))
			draw_rect(Rect2(-24, -22, 48, 44), Color.WHITE if flashing else accent, false, 3.0)
			# Crown prongs + twin receiver slots
			draw_polyline(PackedVector2Array([Vector2(-15, -14), Vector2(-15, -26), Vector2(-5, -18), Vector2(0, -29), Vector2(5, -18), Vector2(15, -26), Vector2(15, -14)]), accent, 2.5)
			draw_rect(Rect2(-11, -6, 6, 16), accent)
			draw_rect(Rect2(5, -6, 6, 16), accent)
			if active:
				draw_rect(Rect2(-20, 26, 40.0 * clampf(_socket_charge / 8.0, 0.0, 1.0), 4), accent)


func is_socket_powered() -> bool:
	return _socket_charge > 0.0


func reset_socket() -> void:
	if prop_kind == "socket":
		_socket_charge = 0.0
		queue_redraw()


func power_from_banana() -> bool:
	if prop_kind != "socket" or _socket_charge > 0.0:
		return false
	_socket_charge = 8.0
	_flash = 0.2
	AudioEngine.play_synth("reply", 0.98, 1.05, -2.0)
	Juice.spawn_shockwave(get_parent(), global_position, 130.0, Color(0.0, 0.96, 1.0))
	var callout := "POWER SURGE! +250" if show_socket_points else "POWER SURGE!"
	var pos := global_position + Vector2(0, -48)
	Juice.spawn_floating_text(get_parent(), pos, callout, Color(0.0, 0.96, 1.0), 19)
	socket_powered.emit(global_position)
	return true


func take_damage(amount: float, _knock: Vector2 = Vector2.ZERO, weapon_id: String = "") -> void:
	if prop_kind == "socket":
		if weapon_id == "banana_parry" or weapon_id == "lasergun":
			power_from_banana()
		elif _socket_charge <= 0.0:
			_flash = 0.08
			Juice.spawn_burst(get_parent(), global_position, Color(1.0, 0.86, 0.18), 4, 120.0, 140.0, 3.0)
			if _socket_hint_cd <= 0.0:
				_socket_hint_cd = 1.4
				Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -40), "PARRY OR RAIL!", Color(1.0, 0.86, 0.18), 13)
		return
	if _destroyed or hp <= 0.0:
		return
	hp -= amount
	_flash = 0.1 if GameData.hit_flash else 0.0
	Juice.spawn_burst(get_parent(), global_position, Color(1.0, 0.9, 0.2), 6, 160.0, 220.0, 4.0)
	if hp <= 0.0:
		_destroy()


func _destroy() -> void:
	if _destroyed:
		return
	_destroyed = true
	var p := get_parent()
	AudioEngine.play_synth("explosion", 0.85, 1.1, -3.0)
	Juice.add_shake(0.55 if prop_kind != "sign" else 0.3)

	match prop_kind:
		"barrel":
			Juice.spawn_shockwave(p, global_position, 155.0, Color(1.0, 0.45, 0.1))
			Juice.spawn_burst(p, global_position, Color(1.0, 0.55, 0.1), 24, 340.0, 380.0, 7.0)
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e.global_position.distance_to(global_position) <= 165.0 and e.has_method("take_damage"):
					var rel: Vector2 = e.global_position - global_position
					var push_dir: Vector2 = rel.normalized() if rel.length_squared() > 0.0001 else Vector2.RIGHT
					e.take_damage(85.0, push_dir * 440.0 + Vector2(0, -240.0), "barrel")
		"core":
			Juice.hitstop(0.08, 0.05)
			Juice.spawn_shockwave(p, global_position, 190.0, Color(0.0, 0.96, 1.0))
			Juice.spawn_burst(p, global_position, Color(0.0, 0.96, 1.0), 30, 380.0, 320.0, 7.0)
			Juice.spawn_floating_text(p, global_position + Vector2(0, -50), "BANANALATOR CORE DESTROYED!", Color(0.0, 0.96, 1.0), 20)
			GameData.add_score(500)
			for i in range(4):
				var b := Area2D.new()
				b.set_script(_pickup_script)
				b.global_position = global_position
				b.set("kind", "banana")
				b.set("velocity", Vector2(_rng.randf_range(-160, 160), _rng.randf_range(-280, -180)))
				p.call_deferred("add_child", b)
		"sign":
			Juice.spawn_burst(p, global_position, Color(0.75, 0.45, 0.2), 20, 260.0, 420.0, 6.0)
			Juice.spawn_floating_text(p, global_position + Vector2(0, -60), "'DOG POOP MAKES ME CRY' — SECRET +500!", Color(1.0, 0.9, 0.2), 18)
			GameData.add_score(500)
			for i in range(3):
				var b := Area2D.new()
				b.set_script(_pickup_script)
				b.global_position = global_position
				b.set("kind", "health" if i == 0 else "banana")
				b.set("velocity", Vector2(_rng.randf_range(-130, 130), -260.0))
				p.call_deferred("add_child", b)

		"terminal":
			AudioEngine.play_synth("unlock", 1.15, 1.3, -3.0)
			Juice.spawn_shockwave(p, global_position, 110.0, Color(0.25, 1.0, 0.45))
			lore_activated.emit(lore_id)

	prop_destroyed.emit(prop_kind, global_position)
	queue_free()
