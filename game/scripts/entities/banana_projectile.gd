extends Area2D

## Spinning alien banana projectile thrown by Bomber Apes & King Bananalator.
## Frodo can SHOOT it mid-air for a "BANANA PARRY!" combo bonus & friendly-fire blast!

var velocity: Vector2 = Vector2(-260, -180)
var fall_gravity: float = 420.0
var damage: int = 12
var parried: bool = false
var grazed: bool = false
var allow_graze: bool = true
var awards_points := true
var owner_player_id: int = -1
var _spin: float = 0.0
var _life: float = 3.5


func _ready() -> void:
	add_to_group("enemy_bananas")
	collision_layer = 16 # enemy_bullets
	collision_mask = 1 | 2 # world, player
	z_index = 34

	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 11.0
	col.shape = c
	add_child(col)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	velocity.y += fall_gravity * delta
	global_position += velocity * delta
	_spin += delta * (18.0 if parried else 11.0)
	if allow_graze and damage > 0 and not parried and not grazed:
		for n in get_tree().get_nodes_in_group("player"):
			if n is CharacterBody2D and is_instance_valid(n) and not bool(n.get("is_downed")):
				var player_body := n as CharacterBody2D
				var d := global_position.distance_to(player_body.global_position)
				if d >= 24.0 and d <= 56.0 and (bool(player_body.get("is_dashing")) or not player_body.is_on_floor()):
					grazed = true
					GameData.act_close_calls += 1
					if awards_points:
						GameData.add_score(35)
					if player_body.get("max_jet_fuel") != null and player_body.get("jet_fuel") != null:
						player_body.set("jet_fuel", minf(float(player_body.get("max_jet_fuel")), float(player_body.get("jet_fuel")) + 15.0))
					AudioEngine.play_synth("near_miss", 0.96, 1.06, -5.0)
					Juice.spawn_burst(get_parent(), global_position, Color(0.0, 0.96, 1.0), 6, 140.0, 120.0, 3.5)
					var callout := "CLOSE CALL! +35" if awards_points else "CLOSE CALL!"
					var pos := player_body.global_position + Vector2(0, -56)
					var cyan := Color(0.0, 0.96, 1.0)
					Juice.spawn_floating_text(get_parent(), pos, callout, cyan, 15)
					break
	if parried and allow_graze and damage > 0:
		for sock in get_tree().get_nodes_in_group("power_sockets"):
			if sock is Node2D and is_instance_valid(sock) and global_position.distance_to((sock as Node2D).global_position) <= 44.0 and sock.has_method("power_from_banana"):
				if bool(sock.call("power_from_banana")):
					Juice.spawn_burst(get_parent(), global_position, Color(0.0, 0.96, 1.0), 12, 220.0, 140.0, 4.5)
					queue_free()
					return
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _spin, Vector2.ONE)
	var col := Color(0.0, 0.96, 1.0) if parried else Color(1.0, 0.92, 0.1)
	# Crisp MS-Paint crescent banana silhouette
	var pts := PackedVector2Array([
		Vector2(-10, -4), Vector2(-3, -9), Vector2(6, -7),
		Vector2(11, 2), Vector2(6, 7), Vector2(1, 0), Vector2(-6, 1)
	])
	draw_colored_polygon(pts, col)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color.BLACK, 2.2)


func set_last_attacker(pid: int) -> void:
	owner_player_id = pid


func deflect_by_player(shot_dir: Vector2) -> void:
	deflect_with_reward(shot_dir, "BANANA PARRY! +75", 75)


func deflect_with_reward(shot_dir: Vector2, label: String = "BANANA PARRY! +75", bonus_score: int = 75) -> void:
	if parried:
		return
	parried = true
	if allow_graze and damage > 0:
		GameData.act_parries += 1
	collision_layer = 8 # now player_bullet!
	collision_mask = 1 | 4 # world, enemies
	var dir: Vector2 = shot_dir.normalized() if shot_dir.length_squared() > 0.0001 else Vector2.RIGHT
	velocity = dir * 680.0
	fall_gravity = 80.0
	_life = 2.0
	AudioEngine.play_synth("banana_parry", 1.15, 1.35, -4.0)
	Juice.hitstop(0.03, 0.1)
	Juice.add_shake(0.18)
	var callout := label if awards_points else label.get_slice(" +", 0)
	var pos := global_position + Vector2(0, -18)
	Juice.spawn_floating_text(get_parent(), pos, callout, Color(0.0, 0.96, 1.0), 15)
	if awards_points:
		GameData.add_score(bonus_score)


func _on_body_entered(body: Node) -> void:
	if is_queued_for_deletion():
		return
	if body.is_in_group("player"):
		if parried or (body.has_method("try_wheelie_parry") and body.try_wheelie_parry(self)):
			return
	if parried:
		if body.has_method("take_damage") and body.is_in_group("enemies"):
			if owner_player_id >= 0 and body.has_method("set_last_attacker"):
				body.set_last_attacker(owner_player_id)
			var knock_dir: Vector2 = velocity.normalized() if velocity.length_squared() > 0.0001 else Vector2.RIGHT
			body.take_damage(45.0, knock_dir * 350.0, "banana_parry")
			_explode(Color(0.0, 0.96, 1.0))
			return
	else:
		if body.is_in_group("player") and body.has_method("take_damage"):
			var push_dir := signf(velocity.x)
			if push_dir == 0.0:
				push_dir = 1.0
			body.take_damage(damage, Vector2(push_dir * 180.0, -140.0))
			_explode(Color(1.0, 0.85, 0.1))
			return
	_explode(Color(1.0, 0.85, 0.1))


func _explode(col: Color) -> void:
	Juice.spawn_burst(get_parent(), global_position, col, 10, 190.0, 260.0, 4.5)
	queue_free()
