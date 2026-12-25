extends CharacterBody2D

## Act Mid-Bosses (Issue #2):
##   Act 1: palm_gorilla         — PALM-CANNON SILVERBACK
##   Act 2: vine_mech            — VINE-STALKER MECHA-CHIMP
##   Act 3: cyber_tank           — CYBER-APE HOVER-TANK (airborne hover!)
##   Act 4: bananalator_overseer — BANANALATOR 336 OVERDRIVE
##   Act 5: elevator_warden      — ORBITAL ELEVATOR WARDEN

signal mid_boss_hp_changed(boss_name: String, hp: float, max_hp: float)
signal mid_boss_defeated(pos: Vector2)

const RING_WINDOW := 1.5
const THROW_WARNING := 0.55
const SALVO_WARNING := 0.42

const CONFIGS: Dictionary = {
	"palm_gorilla": {
		"name": "PALM-CANNON SILVERBACK",
		"hp": 260.0,
		"speed": 175.0,
		"tint": Color(0.55, 1.35, 0.55),
		"glow": Color(0.25, 1.0, 0.35),
		"scale": 1.48,
		"hover": false,
		"fan_count": 3,
		"score": 1200,
	},
	"vine_mech": {
		"name": "VINE-STALKER MECHA-CHIMP",
		"hp": 340.0,
		"speed": 235.0,
		"tint": Color(0.85, 1.45, 0.3),
		"glow": Color(0.6, 1.0, 0.1),
		"scale": 1.45,
		"hover": false,
		"fan_count": 4,
		"score": 1600,
	},
	"cyber_tank": {
		"name": "CYBER-APE HOVER-TANK",
		"hp": 430.0,
		"speed": 210.0,
		"tint": Color(0.4, 0.95, 1.5),
		"glow": Color(0.0, 0.96, 1.0),
		"scale": 1.55,
		"hover": true,
		"fan_count": 4,
		"score": 2000,
	},
	"bananalator_overseer": {
		"name": "BANANALATOR 336 OVERDRIVE",
		"hp": 520.0,
		"speed": 225.0,
		"tint": Color(1.5, 0.95, 0.25),
		"glow": Color(1.0, 0.85, 0.1),
		"scale": 1.62,
		"hover": false,
		"fan_count": 5,
		"score": 2500,
	},
	"elevator_warden": {
		"name": "ORBITAL ELEVATOR WARDEN",
		"hp": 580.0,
		"speed": 235.0,
		"tint": Color(0.95, 0.45, 1.5),
		"glow": Color(0.75, 0.3, 1.0),
		"scale": 1.55,
		"hover": true,
		"fan_count": 5,
		"score": 2800,
	},
}

var boss_id: String = "palm_gorilla"
var stage_width: float = 2240.0
var gravity_scale: float = 1.0
var ground_y: float = 420.0

var boss_name: String = "MID-BOSS"
var max_hp: float = 260.0
var hp: float = 260.0
var ring_time_left := 0.0
var ring_stolen := false
var counter_window := 0.0
var counter_hits := 0
var _cfg: Dictionary = {}
var _facing_right: bool = false
var _anim_frame: int = 0
var _anim_timer: float = 0.0
var _attack_timer: float = 1.3
var _leap_timer: float = 1.8
var _flash_timer: float = 0.0
var _hover_bob: float = 0.0
var _was_on_floor: bool = false
var _rng: RandomNumberGenerator

var _sprite: Sprite2D
var _shader_mat: ShaderMaterial
var _hurt_area: Area2D
var _banana_script := preload("res://scripts/entities/banana_projectile.gd")
var _pickup_script := preload("res://scripts/entities/pickup.gd")
var _death_fx_script := preload("res://scripts/vfx/monkey_death_fx.gd")


func _ready() -> void:
	_rng = GameData.make_entity_rng(4004)
	add_to_group("enemies")
	add_to_group("boss")
	collision_layer = 4
	collision_mask = 1
	z_index = 21

	_cfg = CONFIGS.get(boss_id, CONFIGS["palm_gorilla"])
	boss_name = str(_cfg["name"])
	max_hp = float(_cfg["hp"]) * (1.35 if GameData.coop_mode else 1.0)
	hp = max_hp
	var sc := float(_cfg["scale"])

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(54.0 * sc, 78.0 * sc)
	col.shape = rect
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/monkey.png")
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(0, 0, 81, 92)
	_sprite.scale = Vector2(sc, sc)
	_sprite.show_behind_parent = true
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = load("res://assets/shaders/hit_flash.gdshader")
	_shader_mat.set_shader_parameter("tint_color", _cfg["tint"])
	_shader_mat.set_shader_parameter("outline_glow", 0.75)
	_shader_mat.set_shader_parameter("glow_color", _cfg["glow"])
	_sprite.material = _shader_mat
	add_child(_sprite)

	_hurt_area = Area2D.new()
	_hurt_area.collision_layer = 0
	_hurt_area.collision_mask = 2
	var hcol := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(52.0 * sc, 74.0 * sc)
	hcol.shape = hrect
	_hurt_area.add_child(hcol)
	add_child(_hurt_area)

	AudioEngine.play_synth("boss_roar", 0.95, 1.15, -2.0)
	Juice.add_shake(0.45)
	Juice.spawn_shockwave(get_parent(), global_position, 160.0, _cfg["glow"])
	Juice.spawn_floating_text(
		get_parent(), global_position + Vector2(0, -90), "WARNING: %s!" % boss_name, _cfg["glow"], 22
	)
	mid_boss_hp_changed.emit(boss_name, hp, max_hp)


func _physics_process(delta: float) -> void:
	if hp <= 0.0:
		return
	_flash_timer = maxf(0.0, _flash_timer - delta)
	_hover_bob += delta * 4.0
	var flashing := GameData.hit_flash and _flash_timer > 0.0
	_shader_mat.set_shader_parameter("flash_amount", 1.0 if flashing else 0.0)

	# Let a staggered Silverback land. Neither contact nor another salvo can
	# punish the rider who rolls in to grab the exposed ignition ring.
	if ring_time_left > 0.0:
		ring_time_left = maxf(0.0, ring_time_left - delta)
		velocity.x = 0.0
		velocity.y = maxf(0.0, velocity.y) + 1100.0 * gravity_scale * delta
		move_and_slide()
		queue_redraw()
		return
	if counter_window > 0.0:
		counter_window = maxf(0.0, counter_window - delta)
		velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
		velocity.y = maxf(0.0, velocity.y) + 1100.0 * gravity_scale * delta
		move_and_slide()
		global_position.x = clampf(global_position.x, 70.0, stage_width - 70.0)
		queue_redraw()
		return

	var target := _find_nearest_player()
	var spd := float(_cfg["speed"])
	var is_hover := bool(_cfg["hover"])

	if target != null:
		var dx: float = target.global_position.x - global_position.x
		_facing_right = dx >= 0.0
		if is_hover:
			var desired_x: float = target.global_position.x + (-220.0 if dx > 0.0 else 220.0)
			var approach := clampf((desired_x - global_position.x) * 2.2, -spd, spd)
			velocity.x = lerpf(velocity.x, approach, delta * 4.5)
			var desired_y := 185.0 + sin(_hover_bob) * 42.0
			velocity.y = lerpf(velocity.y, (desired_y - global_position.y) * 4.0, delta * 5.0)
		elif boss_id == "palm_gorilla" and _attack_timer <= THROW_WARNING:
			# Plant the feet so the return shot can reach the fruit first.
			velocity.x = 0.0
		else:
			velocity.x = lerpf(velocity.x, signf(dx) * spd, delta * 5.5)
			_leap_timer -= delta
			if _leap_timer <= 0.0 and is_on_floor():
				velocity.y = -580.0 * sqrt(gravity_scale)
				velocity.x = signf(dx) * spd * 1.45
				_leap_timer = _rng.randf_range(1.6, 2.6)
				AudioEngine.play_synth("dash", 0.6, 0.8, -5.0)

		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_fire_salvo(target.global_position)
			_attack_timer = _rng.randf_range(1.5, 2.2)

	if not is_hover:
		velocity.y += 1100.0 * gravity_scale * delta
		if is_on_floor() and not _was_on_floor:
			# Ground slam shockwave!
			Juice.add_shake(0.38)
			Juice.spawn_shockwave(get_parent(), global_position + Vector2(0, 56), 150.0, _cfg["glow"])
			AudioEngine.play_synth("explosion", 0.85, 1.05, -6.0)
	_was_on_floor = is_on_floor()

	move_and_slide()
	global_position.x = clampf(global_position.x, 70.0, stage_width - 70.0)

	for body in _hurt_area.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			var push_dir := signf(body.global_position.x - global_position.x)
			if push_dir == 0.0:
				push_dir = 1.0
			body.take_damage(16, Vector2(push_dir * 290.0, -210.0))

	_anim_timer += delta
	if _anim_timer >= 0.08:
		_anim_timer = 0.0
		_anim_frame = (_anim_frame + 1) % 5
	var idx := _anim_frame + (5 if _facing_right else 0)
	_sprite.region_rect = Rect2(0, idx * 92, 81, 92)
	queue_redraw()


func _draw() -> void:
	match boss_id:
		"palm_gorilla":
			_draw_mailbag()
		"vine_mech":
			_draw_vine_mech()
		"cyber_tank":
			_draw_cyber_tank()
		"bananalator_overseer":
			_draw_overseer()
		"elevator_warden":
			_draw_warden()
	if boss_id != "palm_gorilla" and counter_window <= 0.0 and _attack_timer <= SALVO_WARNING:
		var hand := Vector2((1.0 if _facing_right else -1.0) * 38.0, -24.0)
		var glow_col: Color = _cfg.get("glow", Color(1.0, 0.85, 0.1))
		draw_circle(hand, 14.0, Color(glow_col.r, glow_col.g, glow_col.b, 0.32))
		draw_arc(hand, 14.0, 0.0, TAU, 16, glow_col, 2.5)
		draw_arc(hand, 8.0, -0.4, PI * 0.9, 12, Color(1.0, 0.94, 0.25), 3.0)
	# Cyber Hover-Tank / Warden levitation thruster platform beneath feet!
	if bool(_cfg.get("hover", false)):
		var col: Color = _cfg["glow"]
		draw_rect(Rect2(-46, 54, 92, 14), Color(0.12, 0.15, 0.24))
		draw_rect(Rect2(-46, 54, 92, 14), col, false, 3.0)
		draw_circle(Vector2(-24, 72), 9.0 + sin(_hover_bob * 3.0) * 3.0, Color(col.r, col.g, col.b, 0.7))
		draw_circle(Vector2(24, 72), 9.0 + sin(_hover_bob * 3.0) * 3.0, Color(col.r, col.g, col.b, 0.7))


func _draw_counter_banner(label: String, max_win: float) -> void:
	var ink := Color("171124")
	var glow: Color = _cfg.get("glow", Color("ffdb4d"))
	var x := clampf(global_position.x, 96.0, stage_width - 96.0) - global_position.x
	var frame := Rect2(x - 87.0, -113.0, 174.0, 32.0)
	draw_rect(frame, ink)
	draw_rect(frame, glow, false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(frame.position.x, -93.0), label,
		HORIZONTAL_ALIGNMENT_CENTER, frame.size.x, 15, Color.WHITE)
	draw_rect(Rect2(x - 82.0, -89.0, 164.0 * clampf(counter_window / max_win, 0.0, 1.0), 5.0), glow)


func _draw_vine_mech() -> void:
	var ink := Color("171124")
	var vine := Color("7cf22e")
	var dir := 1.0 if _facing_right else -1.0
	for side in [-1.0, 1.0]:
		var root := Vector2(side * 24.0, -52.0)
		var elbow := Vector2(side * 58.0, -86.0)
		var tip := Vector2(side * 28.0, -104.0)
		draw_polyline(PackedVector2Array([root, elbow, tip]), ink, 11.0)
		draw_polyline(PackedVector2Array([root, elbow, tip]), vine, 6.0)
		draw_circle(tip, 7.0, ink)
		draw_circle(tip, 4.0, Color("ffdb4d"))
	var basket := Vector2(dir * 48.0, 8.0)
	draw_line(Vector2(dir * 26.0, -24.0), basket + Vector2(0, -16.0), ink, 4.0)
	draw_rect(Rect2(basket - Vector2(18, 14), Vector2(36, 28)), ink)
	draw_rect(Rect2(basket - Vector2(15, 11), Vector2(30, 22)), Color("a85332"))
	draw_rect(Rect2(basket - Vector2(15, 3), Vector2(30, 6)), Color("ffdb4d"))
	if counter_window > 0.0:
		draw_arc(Vector2.ZERO, 52.0, 0.2, PI - 0.2, 16, vine, 5.0)
		draw_arc(Vector2.ZERO, 52.0, PI + 0.2, TAU - 0.2, 16, vine, 5.0)
		_draw_counter_banner("VINE TANGLED! 2X", 1.6)


func _draw_cyber_tank() -> void:
	var ink := Color("171124")
	var cyan := Color("00f5ff")
	var amber := Color("ffbf26")
	var dir := 1.0 if _facing_right else -1.0
	var visor := Rect2(10.0 if _facing_right else -44.0, -44.0, 34.0, 14.0)
	draw_rect(visor, ink)
	draw_rect(Rect2(visor.position + Vector2(3, 3), visor.size - Vector2(6, 6)), cyan)
	# Curved frontal energy shield on the facing side
	var shield_ang := 0.0 if _facing_right else PI
	draw_arc(Vector2(dir * 18.0, -4.0), 50.0, shield_ang - 0.95, shield_ang + 0.95, 18, ink, 11.0)
	draw_arc(Vector2(dir * 18.0, -4.0), 50.0, shield_ang - 0.95, shield_ang + 0.95, 18, cyan, 6.0)
	# Exposed amber routing plug on the rear flank
	var plug := Vector2(-dir * 45.0, 6.0)
	draw_rect(Rect2(plug - Vector2(11, 13), Vector2(22, 26)), ink)
	draw_rect(Rect2(plug - Vector2(8, 10), Vector2(16, 20)), amber)
	for dy in [-5.0, 5.0]:
		draw_line(plug + Vector2(0, dy), plug + Vector2(-dir * 18.0, dy), Color("fff7dc"), 4.0)
	if counter_window > 0.0:
		_draw_counter_banner("PLUG EXPOSED! 2X", 1.4)


func _draw_overseer() -> void:
	var ink := Color("171124")
	var paper := Color("fff7dc")
	var brass := Color("ffd633")
	var dir := 1.0 if _facing_right else -1.0
	# Fan of royal shipping forms behind shoulder
	for i in range(3):
		var ang := (-dir * 0.45) + (float(i) - 1.0) * 0.28
		draw_set_transform(Vector2(-dir * 34.0, -28.0), ang)
		draw_rect(Rect2(-12, -26, 24, 30), ink)
		draw_rect(Rect2(-10, -24, 20, 26), paper)
		draw_line(Vector2(-6, -16), Vector2(6, -16), Color("e8453c"), 3.0)
		draw_line(Vector2(-6, -8), Vector2(4, -8), ink, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0)
	# Oversized brass stamp arm with red ink pad
	var arm := Vector2(dir * 52.0, 4.0)
	draw_line(Vector2(dir * 22.0, -14.0), arm, ink, 12.0)
	draw_line(Vector2(dir * 22.0, -14.0), arm, brass, 6.0)
	draw_rect(Rect2(arm - Vector2(15, 16), Vector2(30, 34)), ink)
	draw_rect(Rect2(arm - Vector2(12, 13), Vector2(24, 22)), brass)
	draw_rect(Rect2(arm + Vector2(-12, 9), Vector2(24, 6)), Color("ff2d3c"))
	if counter_window > 0.0:
		_draw_counter_banner("PRESS JAMMED! 2X", 1.8)


func _draw_warden() -> void:
	var ink := Color("171124")
	var purple := Color("bf4dff")
	var gold := Color("ffdb4d")
	# Overhead crane hook & pulley
	draw_line(Vector2(0, -56), Vector2(0, -86), ink, 7.0)
	draw_circle(Vector2(0, -88), 14.0, ink)
	draw_circle(Vector2(0, -88), 9.0, gold)
	draw_arc(Vector2(0, -68), 12.0, -0.3, PI * 1.4, 12, ink, 5.0)
	# Orbital harness & numbered "05" bolt badge
	draw_rect(Rect2(-38, -14, 76, 16), ink)
	draw_rect(Rect2(-34, -10, 68, 8), purple)
	draw_rect(Rect2(-18, -18, 36, 24), ink)
	draw_rect(Rect2(-15, -15, 30, 18), gold)
	draw_string(ThemeDB.fallback_font, Vector2(-15, -1), "05", HORIZONTAL_ALIGNMENT_CENTER, 30, 13, ink)
	if counter_window > 0.0:
		_draw_counter_banner("WINCH TRIPPED! 2X", 1.6)


func _draw_mailbag() -> void:
	var bag := Vector2(43 if _facing_right else -43, 15)
	var ink := Color("171124")
	var gold := Color("ffdb4d")
	var opened := ring_time_left > 0.0
	draw_rect(Rect2(bag - Vector2(20, 14), Vector2(40, 30)), ink)
	draw_rect(Rect2(bag - Vector2(17, 11), Vector2(34, 24)), gold)
	if opened:
		var center := bag - Vector2(0, 39 + 4 * sin(ring_time_left * 13))
		draw_circle(center, 19, ink)
		draw_arc(center, 13, 0, TAU, 36, Color.WHITE, 10, true)
		draw_arc(center, 13, 0, TAU, 36, Color("ff243d"), 6, true)
	else:
		draw_polyline([bag + Vector2(-18, -10), bag, bag + Vector2(18, -10)], ink, 3)
		if _attack_timer > THROW_WARNING:
			return

	var label := "WHEELIE FOR RING" if opened else "PARRY BANANA"
	var x := clampf(global_position.x, 96, stage_width - 96) - global_position.x
	var frame := Rect2(x - 87, -113, 174, 32)
	draw_rect(frame, ink)
	draw_rect(frame, gold, false, 2)
	draw_string(ThemeDB.fallback_font, Vector2(frame.position.x, -93), label,
		HORIZONTAL_ALIGNMENT_CENTER, frame.size.x, 15, Color.WHITE)
	if opened:
		draw_rect(Rect2(x - 82, -89, 164 * ring_time_left / RING_WINDOW, 5), gold)


func _find_nearest_player() -> Node2D:
	var best: Node2D = null
	var best_d := 99999.0
	for n in get_tree().get_nodes_in_group("player"):
		if n is Node2D and is_instance_valid(n) and not bool(n.get("is_downed")):
			var d := global_position.distance_to(n.global_position)
			if d < best_d:
				best_d = d
				best = n
	return best


func _fire_salvo(target_pos: Vector2) -> void:
	var cnt: int = int(_cfg["fan_count"])
	var rel: Vector2 = target_pos - global_position
	var base: Vector2 = rel.normalized() if rel.length_squared() > 0.0001 else Vector2(1.0 if _facing_right else -1.0, 0.0)
	for i in range(cnt):
		var spread := lerpf(-0.48, 0.48, float(i) / maxf(1.0, float(cnt - 1)))
		var dir := base.rotated(spread)
		var b := Area2D.new()
		b.set_script(_banana_script)
		b.global_position = global_position + Vector2(0, -18)
		if boss_id == "palm_gorilla":
			b.global_position.x += 52.0 if _facing_right else -52.0
		b.set("velocity", dir * 350.0 + Vector2(0, -90.0))
		b.set("fall_gravity", 260.0)
		get_parent().add_child(b)
	AudioEngine.play_synth("dash", 1.2, 1.4, -7.0)


func take_damage(amount: float, knock: Vector2 = Vector2.ZERO, weapon_id: String = "") -> void:
	# Several overlapping hits can arrive before queue_free takes effect.
	if hp <= 0.0:
		return
	if boss_id == "palm_gorilla":
		if weapon_id == "banana_parry" and hp > amount and ring_time_left <= 0.0:
			ring_time_left = RING_WINDOW
			AudioEngine.play_synth("unlock")
			queue_redraw()
		elif weapon_id == "dash" and ring_time_left > 0.0:
			ring_stolen = true
			amount = hp
	elif boss_id == "vine_mech":
		if counter_window > 0.0:
			amount *= 2.0
		elif weapon_id == "banana_parry" and hp > amount:
			counter_window = 1.6
			counter_hits += 1
			AudioEngine.play_synth("unlock")
			Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -82), "VINE TANGLED!", Color(0.5, 1.0, 0.2), 19)
			queue_redraw()
	elif boss_id == "cyber_tank":
		var facing_dir := 1.0 if _facing_right else -1.0
		var is_rear_flank := absf(knock.x) > 1.0 and signf(knock.x) == facing_dir
		if counter_window > 0.0:
			amount *= 2.0
		elif weapon_id == "banana_parry" or is_rear_flank:
			amount *= 1.75
			counter_window = 1.4
			counter_hits += 1
			AudioEngine.play_synth("unlock")
			Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -82), "PLUG HIT!", Color(1.0, 0.85, 0.15), 19)
			queue_redraw()
		else:
			amount *= 0.75
			Juice.spawn_burst(get_parent(), global_position + Vector2(facing_dir * 38.0, 0.0), Color(0.0, 0.96, 1.0), 6, 150.0, 140.0, 3.5)
	elif boss_id == "bananalator_overseer":
		if counter_window > 0.0:
			amount *= 2.0
		elif weapon_id == "banana_parry" and hp > amount:
			counter_window = 1.8
			counter_hits += 1
			AudioEngine.play_synth("unlock")
			Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -82), "PRESS JAMMED!", Color(1.0, 0.85, 0.15), 19)
			queue_redraw()
	elif boss_id == "elevator_warden":
		if counter_window > 0.0:
			amount *= 2.0
		elif weapon_id == "banana_parry" and hp > amount:
			counter_window = 1.6
			counter_hits += 1
			AudioEngine.play_synth("unlock")
			Juice.spawn_floating_text(get_parent(), global_position + Vector2(0, -82), "WINCH TRIPPED!", Color(0.8, 0.45, 1.0), 19)
			queue_redraw()
	hp = maxf(0.0, hp - amount)
	_flash_timer = 0.09
	velocity += knock * 0.22
	if not ring_stolen:
		var offset := Vector2(_rng.randf_range(-20, 20), -15 if ring_time_left > 0.0 else -65)
		Juice.spawn_floating_text(
			get_parent(), global_position + offset, "%d" % int(amount), Color(1.0, 0.92, 0.2), 15
		)
	mid_boss_hp_changed.emit(boss_name, hp, max_hp)

	if hp <= 0.0:
		_die()


func _die() -> void:
	var p := get_parent()
	AudioEngine.play_monkey_die(false)
	AudioEngine.play_synth("explosion", 0.65, 0.8, -1.0)
	Juice.hitstop(0.11, 0.05)
	Juice.add_shake(0.85)
	Juice.rumble_all(0.7, 1.0, 0.3)

	var fx := Node2D.new()
	fx.set_script(_death_fx_script)
	fx.global_position = global_position
	fx.scale = Vector2(1.6, 1.6)
	fx.set("facing_right", _facing_right)
	p.add_child(fx)

	Juice.spawn_brain_splatter(p, global_position)
	Juice.spawn_shockwave(p, global_position, 240.0, _cfg["glow"])
	var message := "RING STOLEN!" if ring_stolen else "%s DESTROYED!" % boss_name
	Juice.spawn_floating_text(p, global_position + Vector2(0, -85), message, Color(0.25, 1.0, 0.3), 24)
	GameData.add_kill(int(_cfg["score"]))

	# Jackpot loot drop!
	for i in range(6):
		var drop := Area2D.new()
		drop.set_script(_pickup_script)
		drop.global_position = global_position
		drop.set("kind", "health" if i == 0 else "banana")
		drop.set("velocity", Vector2(_rng.randf_range(-210, 210), _rng.randf_range(-320, -180)))
		drop.set("ground_y", ground_y)
		p.call_deferred("add_child", drop)

	mid_boss_hp_changed.emit(boss_name, 0.0, max_hp)
	mid_boss_defeated.emit(global_position)
	queue_free()
