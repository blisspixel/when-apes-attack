extends Node

## Arcade Game-Feel ("Juice") singleton:
## Camera trauma shake, hitstop impact freeze frames, floating callout text,
## green-brain splatters, blue-flame embers, shockwaves, and brass shell casings.

var trauma: float = 0.0
var _hitstop_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if GameData.deterministic_seed_enabled:
		_rng.seed = GameData.deterministic_seed ^ 0x55AA55AA
	else:
		_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	var unscaled_dt := delta / maxf(Engine.time_scale, 0.001)
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - unscaled_dt * 2.4)
	if _hitstop_timer > 0.0:
		_hitstop_timer -= unscaled_dt
		if _hitstop_timer <= 0.0:
			Engine.time_scale = 1.0


func add_shake(amount: float) -> void:
	if not GameData.controls.reduced:
		trauma = minf(1.0, trauma + amount * GameData.shake_intensity)


func get_shake_offset() -> Vector2:
	if GameData.controls.reduced or trauma <= 0.001 or GameData.shake_intensity <= 0.01:
		return Vector2.ZERO
	var power := trauma * trauma * 18.0 * GameData.shake_intensity
	return Vector2(
		_rng.randf_range(-power, power),
		_rng.randf_range(-power, power)
	)


func hitstop(duration: float = 0.04, scale: float = 0.06) -> void:
	if GameData.controls.reduced or not GameData.hitstop_enabled:
		return
	Engine.time_scale = scale
	_hitstop_timer = maxf(_hitstop_timer, duration)


func reset() -> void:
	trauma = 0.0
	_hitstop_timer = 0.0
	Engine.time_scale = 1.0


func rumble(weak: float = 0.25, strong: float = 0.4, duration: float = 0.12, device_id: int = -1) -> void:
	if not GameData.rumble_enabled:
		return
	var connected := Input.get_connected_joypads()
	if connected.is_empty():
		return
	if device_id == -2:
		rumble_all(weak, strong, duration)
		return
	var target_dev := device_id
	if target_dev < 0:
		target_dev = SeatInput.get_seat_device(0)
	if target_dev < 0 or not (target_dev in connected):
		return
	Input.start_joy_vibration(target_dev, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), duration)


func rumble_all(weak: float = 0.25, strong: float = 0.4, duration: float = 0.12) -> void:
	if not GameData.rumble_enabled:
		return
	var connected := Input.get_connected_joypads()
	if connected.is_empty():
		return
	for dev in SeatInput.get_active_seat_devices():
		if dev >= 0 and dev in connected:
			Input.start_joy_vibration(dev, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), duration)


func spawn_burst(parent: Node, pos: Vector2, color: Color, count: int = 12, speed: float = 240.0, gravity: float = 420.0, size: float = 5.0) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = maxi(2, int(round(count * 0.35))) if GameData.controls.reduced else count
	p.lifetime = 0.45
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, gravity)
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.3
	p.color = color
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func spawn_brain_splatter(parent: Node, pos: Vector2, dir_x: float = 1.0) -> void:
	## Signature 2000 -> 2026 neon-green alien monkey brain pop + ghostly blue embers!
	spawn_burst(parent, pos, Color(0.22, 1.0, 0.14), 18, 290.0, 560.0, 6.0)
	spawn_burst(parent, pos + Vector2(dir_x * 8.0, -6.0), Color(0.45, 0.72, 1.0), 12, 160.0, -190.0, 5.0)


func spawn_shell_casing(parent: Node, pos: Vector2, facing: float) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 1
	p.lifetime = 0.65
	p.direction = Vector2(-facing, -1.6).normalized()
	p.spread = 22.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 185.0
	p.gravity = Vector2(0, 680.0)
	p.scale_amount_min = 3.5
	p.scale_amount_max = 4.0
	p.color = Color(1.0, 0.85, 0.25)
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func spawn_floating_text(parent: Node, pos: Vector2, text: String, color: Color = Color.YELLOW, font_size: int = 16) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos - Vector2(40, 12)
	lbl.z_index = 90
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	parent.add_child(lbl)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 44.0, 0.72).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.22)
	tw.chain().tween_callback(lbl.queue_free)


func spawn_shockwave(parent: Node, pos: Vector2, max_radius: float = 95.0, color: Color = Color(0.0, 0.95, 1.0)) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var ring := Node2D.new()
	ring.position = pos
	ring.z_index = 40
	ring.set_script(preload("res://scripts/vfx/shockwave_ring.gd"))
	ring.set("max_radius", max_radius)
	ring.set("ring_color", color)
	parent.add_child(ring)
