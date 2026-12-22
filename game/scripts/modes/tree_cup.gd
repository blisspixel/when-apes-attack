extends Node2D

## The Last Tree Cup. Keep the moon's last seed airborne.
## Solo play is a three-stripe trick shot challenge. Local play is first to three.

signal return_to_menu

enum State { READY, LIVE, POINT, PAUSED, FINISHED }

const Actions := preload("res://scripts/ui/arcade_actions.gd")
const Rider = preload("res://scripts/modes/tree_cup_rider.gd")
const Court = preload("res://scripts/modes/tree_cup_court.gd")
const WIN := 3
const TARGETS := [730.0, 862.0, 596.0]
const TRICKS := ["LOB", "DRIVE", "HOVER"]
const SERVES := [220.0, 300.0, 140.0]
const FLOOR_Y := 440.0
const MID := 480.0
const RADIUS := 17.0
const GROUND := FLOOR_Y - RADIUS
const GRAVITY := 830.0
const ORIGIN := Vector2(MID, 137)

var coop_mode := false
var decorative_trees := false
var state := State.READY
var riders: Array[Rider] = []
var scores: Array[int] = [0, 0]
var gardens: Array[Vector2] = []
var ball := ORIGIN
var velocity := Vector2.ZERO
var rally := 0
var longest := 0
var last_shot := ""
var target_x: float = TARGETS[0]
var banner := ""
var clock := 0.0
var _actions: Actions
var trail: Array[Vector2] = []

var _world: Node2D
var _receiver := 0
var _serve_count := 0
var _next_serve := 0.0
var _resume_state := State.READY
var _disconnect_paused := false
var _previous_coop: bool
var _previous_upgrades: Dictionary
var _previous_combo: int


func _ready() -> void:
	_previous_coop = GameData.coop_mode
	_previous_upgrades = GameData.owned_upgrades
	_previous_combo = GameData.combo
	GameData.coop_mode = coop_mode
	GameData.owned_upgrades = {}
	GameData.combo = 0
	SeatInput.register_gameplay_owner(self)
	SeatInput.seat_pause_pressed.connect(_pause)
	SeatInput.seat_controller_disconnected.connect(_disconnect)
	SeatInput.seat_controller_reassigned.connect(_reconnect)
	AudioEngine.play_music("jungle")
	add_child(Court.new())
	_actions = Actions.new(
		281, _pause, _rematch, return_to_menu.emit, _reconnect, "Rematch"
	)
	add_child(_actions)
	_rematch()


func _exit_tree() -> void:
	if SeatInput.seat_pause_pressed.is_connected(_pause):
		SeatInput.seat_pause_pressed.disconnect(_pause)
	if SeatInput.seat_controller_disconnected.is_connected(_disconnect):
		SeatInput.seat_controller_disconnected.disconnect(_disconnect)
	if SeatInput.seat_controller_reassigned.is_connected(_reconnect):
		SeatInput.seat_controller_reassigned.disconnect(_reconnect)
	SeatInput.unregister_gameplay_owner(self)
	GameData.coop_mode = _previous_coop
	GameData.owned_upgrades = _previous_upgrades
	GameData.combo = _previous_combo


func _wall(bounds: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = bounds.get_center()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = bounds.size
	shape.shape = rect
	body.add_child(shape)
	_world.add_child(body)


func _rematch() -> void:
	# Clear frozen particles and dash trails along with the previous riders.
	if _world:
		_world.free()
	riders.clear()
	_world = Node2D.new()
	add_child(_world)
	_wall(Rect2(0, FLOOR_Y, 960, 100))
	_wall(Rect2(0, 0, 960, 82))
	_wall(Rect2(463, 82, 34, FLOOR_Y - 82))
	for seat in range(2 if coop_mode else 1):
		var rider := Rider.new()
		rider.player_id = seat
		rider.position = Vector2(220 if seat == 0 else 740, FLOOR_Y - 33)
		rider.stage_width = 960
		_world.add_child(rider)
		rider.set_process_unhandled_input(false)
		riders.append(rider)
	scores = [0, 0]
	gardens.clear()
	trail.clear()
	ball = ORIGIN
	velocity = Vector2.ZERO
	clock = 0
	rally = 0
	longest = 0
	last_shot = ""
	target_x = TARGETS[0]
	_receiver = 0
	_serve_count = 0
	_set_state(State.READY)


func _physics_process(delta: float) -> void:
	if state in [State.PAUSED, State.FINISHED]:
		return
	clock += delta
	match state:
		State.READY:
			for rider in riders:
				if rider.wants_serve:
					_serve()
					break
		State.POINT:
			if clock >= _next_serve:
				_serve()
		State.LIVE:
			_step_seed(delta)


func _serve() -> void:
	state = State.LIVE
	ball = ORIGIN
	trail.clear()
	last_shot = ""
	rally = 0
	var drop: float = SERVES[_serve_count % SERVES.size()]
	_serve_count += 1
	_launch(drop if _receiver == 0 else 960 - drop, 1.24)
	AudioEngine.play_synth("banana", 0.72, 0.76)


func _launch(x: float, flight: float) -> void:
	# Solve the same ballistic arc we integrate during flight. The shadow and
	# projected landing stripe remain accurate even for a high airborne volley.
	velocity = (Vector2(x, GROUND) - ball) / flight
	velocity.y -= 0.5 * GRAVITY * flight


func landing_x() -> float:
	# The last step can end below the court. A small negative flight time
	# recovers the precise contact point so edge shots match the preview.
	var height := GROUND - ball.y
	var disc := maxf(0, velocity.y * velocity.y + 2.0 * GRAVITY * height)
	var flight := (sqrt(disc) - velocity.y) / GRAVITY
	return ball.x + velocity.x * flight


func is_match_point() -> bool:
	return state in [State.LIVE, State.POINT] and (scores[0] == WIN - 1 or scores[1] == WIN - 1)


func sapling_bend(plant: Vector2) -> float:
	if decorative_trees or state != State.LIVE or velocity.y <= 0.0:
		return 0.0
	var lx := landing_x()
	if absf(plant.x - lx) < 60.0 and absf(ball.x - plant.x) < 110.0 and ball.y > GROUND - 170.0:
		return clampf((ball.y - (GROUND - 170.0)) / 124.0, 0.0, 1.0)
	return 0.0


func _step_seed(delta: float) -> void:
	trail.push_front(ball)
	if trail.size() > 10:
		trail.pop_back()
	ball += velocity * delta + Vector2.DOWN * 0.5 * GRAVITY * delta * delta
	velocity.y += GRAVITY * delta
	# A player can only meet an incoming seed on their side of the net.
	for rider in riders:
		var facing := 1.0 if rider.player_id == 0 else -1.0
		if (ball.x - MID) * facing >= 0 or velocity.x * facing > 0:
			continue
		var reach := 90.0 if rider.is_dashing else 65.0
		if rider.position.distance_to(ball) <= reach:
			_volley(rider, facing)
			return
	if not decorative_trees and velocity.y > 0 and ball.y >= GROUND - 46:
		for plant in gardens:
			if absf(plant.x - landing_x()) < 60 and absf(ball.x - plant.x) < 65:
				gardens.erase(plant)
				# In solo games a spring saves a miss but cannot win a
				# stripe for the player. It lands between the two far targets.
				var far: float = 810 if coop_mode else (TARGETS[0] + TARGETS[1]) / 2
				_launch(far if plant.x < MID else 150, 1.4)
				_returned("SPRING", Court.LEAF)
				return
	if ball.y >= GROUND and velocity.y > 0:
		ball = Vector2(landing_x(), GROUND)
		_land()


func _volley(rider: Rider, facing: float) -> void:
	var shot := "LOB"
	var x := 730.0
	var flight := 1.55
	if rider.is_dashing:
		shot = "DRIVE"
		x = 862
		flight = 0.92
	elif not rider.is_on_floor():
		shot = "HOVER"
		x = 596
		flight = 1.03
	# Moving toward the net adds distance. In versus, off-centre contacts
	# change the angle so two parked riders cannot exchange identical lobs.
	x += rider.roll * facing * 38
	if coop_mode:
		var leverage := minf(3.8, 1.55 + rally * 0.8)
		x += (ball.x - rider.position.x) * facing * leverage
		flight *= maxf(0.80, 1.0 - rally * 0.025)
	x = clampf(x, 530, 922)
	_launch(x if facing > 0 else 960 - x, flight)
	_returned(shot, Court.GOLD if facing > 0 else Court.ICE)
	var device := SeatInput.get_seat_device(rider.player_id)
	if device >= 0:
		Juice.rumble(0.3, 0.2, 0.08, device)


func _returned(shot: String, color: Color) -> void:
	rally += 1
	longest = maxi(longest, rally)
	last_shot = shot
	var pitch := minf(1.5, 0.85 + rally * 0.075)
	AudioEngine.play_synth("banana_parry", pitch, pitch)
	Juice.spawn_burst(_world, ball, color, 10, 160)
	Juice.spawn_shockwave(_world, ball, 60, color)


func _land() -> void:
	velocity = Vector2.ZERO
	trail.clear()
	state = State.POINT
	_next_serve = clock + 1.3
	var scorer := 0 if ball.x > MID else 1
	if not coop_mode and scorer == 0 and absf(ball.x - target_x) > 60:
		banner = "OFF TARGET   /   TRY AGAIN"
		AudioEngine.play_synth("punch")
		return
	gardens.append(Vector2(ball.x, FLOOR_Y))
	scores[scorer] += 1
	_receiver = 1 - scorer if coop_mode else 0
	banner = "P%d SCORES" % (scorer + 1)
	if not coop_mode:
		banner = "STRIPE HIT" if scorer == 0 else "PYRAMID SCORES"
		target_x = TARGETS[mini(WIN - 1, scores[0])]
	AudioEngine.play_synth("unlock")
	Juice.spawn_burst(_world, ball, Court.LEAF, 20, 260)
	Juice.rumble_all(0.2, 0.32, 0.12)
	if scores[scorer] == WIN:
		banner = "P%d WINS THE CUP" % (scorer + 1)
		if not coop_mode:
			banner = "ALL STRIPES HIT" if scorer == 0 else "PYRAMID WINS"
		_set_state(State.FINISHED)


func _set_state(next: State) -> void:
	state = next
	var stopped := state in [State.PAUSED, State.FINISHED]
	_world.process_mode = PROCESS_MODE_DISABLED if stopped else PROCESS_MODE_INHERIT
	SeatInput.pause_overlay_active = stopped
	_actions.update_choices(SeatInput.pause_overlay_active, state == State.FINISHED)
	SeatInput.clear_all_states()


func _pause(_seat := -1) -> void:
	if state == State.FINISHED or SeatInput.reassign_mode:
		return
	if state == State.PAUSED:
		_set_state(_resume_state)
	else:
		_resume_state = state
		_set_state(State.PAUSED)


func _disconnect(_seat: int, _device: int) -> void:
	_actions.hide()
	_disconnect_paused = state not in [State.PAUSED, State.FINISHED]
	if _disconnect_paused:
		_resume_state = state
		_set_state(State.PAUSED)


func _reconnect(_seat: int, _device: int) -> void:
	_actions.update_choices(SeatInput.pause_overlay_active, state == State.FINISHED)
	if _disconnect_paused:
		_set_state(_resume_state)
