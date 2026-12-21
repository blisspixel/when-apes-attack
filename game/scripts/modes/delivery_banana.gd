extends "res://scripts/entities/banana_projectile.gd"

## Harmless practice toss. Only a shot back toward the chute powers its socket.
## The campaign projectile's score and damage handlers stay out of the relay.

signal charged(player_id: int)

const ART := preload("res://assets/arcade/crown_banana.png")

var socket: Vector2
var _returning := false
var _deflector := -1


func _ready() -> void:
	super()
	allow_graze = false
	damage = 0
	collision_mask = 0
	position = socket
	scale = Vector2.ONE * 1.65
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	velocity = Vector2(signf(socket.x - 480.0) * 245, -46)
	fall_gravity = 66
	_life = 1.62


func set_last_attacker(player_id: int) -> void:
	# Simultaneous hits must credit the first shot that redirected this toss.
	if not parried:
		_deflector = player_id


func deflect_by_player(shot_dir: Vector2) -> void:
	if parried:
		return
	parried = true
	collision_layer = 0
	# A shot can meet the toss on its first frame, still inside the socket.
	_returning = shot_dir.x * signf(velocity.x) < -0.25
	velocity = position.direction_to(socket) * 750 if _returning else shot_dir * 540
	fall_gravity = 0
	_life = 0.75
	AudioEngine.play_synth("banana_parry")
	Juice.spawn_burst(get_parent(), position, Color.AQUA, 9)


func _physics_process(delta: float) -> void:
	if _returning and position.distance_to(socket) <= 12.0 + velocity.length() * delta:
		charged.emit(_deflector)
		queue_free()
		return
	if not _returning and _life <= delta:
		AudioEngine.play_synth("near_miss", 1.0, 1.0)
	super(delta)


func _draw() -> void:
	var tint := Color.AQUA if parried else Color("ffdc36")
	draw_circle(Vector2.ZERO, 17, Color(tint, 0.18))
	draw_arc(Vector2.ZERO, 14, _spin, _spin + 4.8, 24, tint, 1.0, true)
	draw_set_transform(Vector2.ZERO, 0.23 * sin(_spin), Vector2.ONE)
	for dx in [-5, 2]:
		draw_rect(Rect2(dx, 8, 3, 6), Color("fff7dc"))
	draw_texture_rect(ART, Rect2(-14, -14, 28, 28), false)
