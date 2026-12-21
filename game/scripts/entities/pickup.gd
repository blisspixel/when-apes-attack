extends Area2D

## Collectible pickups:
##   - "banana": Golden Banana currency for the Bananalator Scrap Shop
##   - "health": Medkit that plays the lost July 2000 `healthup.wav`!
##   - "ammo":   Refills active/special weapon ammo
##   - "weapon": Unlocks Nick Seal's Shotgun / Minigun / Lasergun from weapons.cpp!

var kind: String = "banana" # banana, health, ammo, weapon
var weapon_id: String = "shotgun"
var velocity: Vector2 = Vector2(0, -190)
var ground_y: float = 420.0
var _bob: float = 0.0
var _life: float = 18.0
var _collected: bool = false
var _rng: RandomNumberGenerator


func _ready() -> void:
	_rng = GameData.make_entity_rng(2002)
	collision_layer = 32 # pickups
	collision_mask = 2 # player
	z_index = 22
	_bob = _rng.randf() * TAU

	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 22.0 if kind == "weapon" else 16.0
	col.shape = c
	add_child(col)

	if kind == "weapon":
		_life = 999.0 # Never despawn a stage's weapon unlock crate!

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_bob += delta * 5.0
	if kind != "weapon":
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return

	# Gravity & floor bounce
	if global_position.y < ground_y - 18.0 or velocity.y < 0.0:
		velocity.y += 720.0 * delta
		global_position += velocity * delta
		velocity.x = lerpf(velocity.x, 0.0, delta * 3.0)
		if global_position.y >= ground_y - 18.0:
			global_position.y = ground_y - 18.0
			if absf(velocity.y) > 90.0:
				velocity.y = -velocity.y * 0.42
			else:
				velocity.y = 0.0

	# Magnetic pull toward nearest living (non-downed) player when nearby; injured riders draw medkits first
	if kind != "weapon":
		var nearest_player: Node2D = null
		var best_dist := 125.0
		if kind == "health":
			var injured_dist := 155.0
			for n in get_tree().get_nodes_in_group("player"):
				if n is Node2D and is_instance_valid(n) and not bool(n.get("is_downed")) and n.has_method("_get_hp"):
					var dist := global_position.distance_to(n.global_position)
					if int(n.call("_get_hp")) < GameData.max_health and dist < injured_dist:
						injured_dist = dist
						nearest_player = n
		if nearest_player == null:
			for n in get_tree().get_nodes_in_group("player"):
				if n is Node2D and is_instance_valid(n) and not bool(n.get("is_downed")):
					var dist := global_position.distance_to(n.global_position)
					if dist < best_dist:
						best_dist = dist
						nearest_player = n
		if nearest_player != null:
			global_position = global_position.move_toward(nearest_player.global_position, 440.0 * delta)

	queue_redraw()


func _draw() -> void:
	var y_off := sin(_bob) * 4.5
	var center := Vector2(0, y_off)
	match kind:
		"banana":
			draw_circle(center, 14.0, Color(1.0, 0.9, 0.1, 0.22))
			var pts := PackedVector2Array([
				center + Vector2(-9, -2), center + Vector2(-2, -9), center + Vector2(8, -6),
				center + Vector2(10, 4), center + Vector2(3, 8), center + Vector2(0, 1), center + Vector2(-6, 3)
			])
			draw_colored_polygon(pts, Color(1.0, 0.92, 0.15))
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color.BLACK, 2.0)
		"health":
			draw_circle(center, 18.0, Color(0.2, 1.0, 0.35, 0.22))
			draw_rect(Rect2(center - Vector2(12, 10), Vector2(24, 20)), Color.WHITE)
			draw_rect(Rect2(center - Vector2(12, 10), Vector2(24, 20)), Color.BLACK, false, 2.0)
			draw_rect(Rect2(center - Vector2(3, 7), Vector2(6, 14)), Color(0.15, 0.92, 0.25))
			draw_rect(Rect2(center - Vector2(7, 3), Vector2(14, 6)), Color(0.15, 0.92, 0.25))
		"ammo":
			draw_circle(center, 17.0, Color(1.0, 0.65, 0.1, 0.22))
			draw_rect(Rect2(center - Vector2(12, 9), Vector2(24, 18)), Color(0.95, 0.6, 0.12))
			draw_rect(Rect2(center - Vector2(12, 9), Vector2(24, 18)), Color.BLACK, false, 2.0)
			draw_rect(Rect2(center - Vector2(8, 3), Vector2(16, 6)), Color(1.0, 0.95, 0.3))
		"weapon":
			var wcol: Color = GameData.WEAPONS[weapon_id]["color"]
			draw_circle(center, 28.0 + sin(_bob * 2.0) * 4.0, Color(wcol.r, wcol.g, wcol.b, 0.28))
			draw_rect(Rect2(center - Vector2(18, 14), Vector2(36, 28)), Color(0.12, 0.14, 0.24))
			draw_rect(Rect2(center - Vector2(18, 14), Vector2(36, 28)), wcol, false, 3.0)
			draw_line(center + Vector2(-10, 0), center + Vector2(10, 0), wcol, 5.0)
			draw_line(center + Vector2(2, 0), center + Vector2(2, 8), wcol, 4.0)


func _on_body_entered(body: Node) -> void:
	if _collected or not body.is_in_group("player") or bool(body.get("is_downed")):
		return
	_collected = true
	match kind:
		"banana":
			GameData.bananas += 1
			GameData.add_score(50)
			AudioEngine.play_synth("banana", 0.95, 1.15, -6.0)
			Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -24), "+1 BANANA", Color(1.0, 0.92, 0.2), 13)
		"health":
			var target_rider := body
			var shared_heal := false
			if GameData.coop_mode and body.has_method("_get_hp") and int(body.call("_get_hp")) >= GameData.max_health:
				for n in get_tree().get_nodes_in_group("player"):
					if n != body and n is Node2D and is_instance_valid(n) and not bool(n.get("is_downed")) and n.has_method("_get_hp") and int(n.call("_get_hp")) < GameData.max_health:
						target_rider = n
						shared_heal = true
						break
			if target_rider.has_method("heal"):
				target_rider.heal(30)
				if shared_heal:
					GameData.act_team_assists += 1
					Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -34), "TEAM HEAL +30!", Color(0.25, 1.0, 0.45), 16)
		"ammo":
			var refilled := false
			for wid in ["lasergun", "minigun", "shotgun"]:
				if GameData.weapons[wid]["have"]:
					var max_a: int = GameData.WEAPONS[wid]["max_ammo"]
					GameData.grant_weapon(wid, int(max_a * 0.35))
					refilled = true
			if not refilled:
				GameData.add_score(100)
			AudioEngine.play_synth("unlock", 1.1, 1.25, -7.0)
			Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -28), "AMMO +35%!", Color(1.0, 0.72, 0.15), 15)
		"weapon":
			var wname: String = GameData.WEAPONS[weapon_id]["name"]
			var wcol: Color = GameData.WEAPONS[weapon_id]["color"]
			GameData.grant_weapon(weapon_id)
			AudioEngine.play_synth("unlock", 0.95, 1.05, -2.0)
			Juice.add_shake(0.32)
			Juice.spawn_shockwave(get_parent(), global_position, 120.0, wcol)
			Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -45), "UNLOCKED: %s!" % wname, wcol, 20)
	queue_free()
