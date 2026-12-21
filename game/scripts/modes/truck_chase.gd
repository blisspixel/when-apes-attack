extends Node2D
## Standalone Act 1 route test. Each rider owns their jump, weapon and recovery.
## The camera follows the truck. A stronger rider can lead the pair to a depot
## but the lift waits for both of them.

signal return_to_menu

enum Stage { HEIST, CANOPY, SORTING, SILVERBACK, LIFT, HOME }

const Depot := preload("res://scripts/modes/depot.gd")
const Actions := preload("res://scripts/ui/arcade_actions.gd")
const View := preload("res://scripts/modes/chase_view.gd")
const LENGTH := [180.0, 540.0, 400.0]
const BELT := 149.0
const REACH := 565.0
const WINDUP := 0.65
const KNOCK_GAP := 0.26


class Courier:
	var seat: int
	var x: float
	var height := 0.0
	var velocity := 0.0
	var fuel := 1.0
	var dash := 0.0
	var recovery := 0.0
	var reload := 0.0
	var fire := false
	var hop := false
	var wheelie := false
	var boarded := false
	var on_belt := false

	func _init(id: int) -> void:
		seat = id
		x = 210 - id * 104


var checkpoint: Dictionary = {}
var _bookmark: Dictionary = {}
var pair := false
var riders: Array[Courier] = []
var stage := Stage.HEIST
var clock := 0.0
var age := 0.0
var metres := 0.0
var progress := 0.0
var stopped := false
var canopy := false
var shortcut := 0.0
var power_seat := -1
var fruit := -1.0
var returning := -1
var hazard := -1.0
var windup := 0.0
var knocks := 0
var knock_time := 0.0
var stamp := -1.0
var drop := 0.0
var boss_hp := 36
var window := 0.0
var stole := false
var spills := 0
var gate := 0.0
var notice := ""
var notice_time := 0.0
var _next_hazard := 0.0
var _next_toss := 0.0
var _old_pair: bool
var _actions: Actions


func _ready() -> void:
	_old_pair = GameData.coop_mode
	GameData.coop_mode = pair
	SeatInput.register_gameplay_owner(self)
	SeatInput.seat_pause_pressed.connect(_pause)
	SeatInput.seat_controller_disconnected.connect(_lost)
	SeatInput.seat_controller_reassigned.connect(_back)
	AudioEngine.play_music("jungle")
	add_child(View.new())
	_actions = Actions.new(300, _pause, _restart, return_to_menu.emit, _back)
	add_child(_actions)
	_restart()


func _exit_tree() -> void:
	if SeatInput.seat_pause_pressed.is_connected(_pause):
		SeatInput.seat_pause_pressed.disconnect(_pause)
	if SeatInput.seat_controller_disconnected.is_connected(_lost):
		SeatInput.seat_controller_disconnected.disconnect(_lost)
	if SeatInput.seat_controller_reassigned.is_connected(_back):
		SeatInput.seat_controller_reassigned.disconnect(_back)
	SeatInput.unregister_gameplay_owner(self)
	GameData.coop_mode = _old_pair


func _restart() -> void:
	riders.clear()
	for seat in 2 if pair else 1:
		riders.append(Courier.new(seat))
	clock = 0
	metres = 0
	shortcut = 0
	spills = 0
	boss_hp = 36
	power_seat = -1
	stole = false
	canopy = false
	window = 0
	gate = 0
	notice_time = 0
	if checkpoint.is_empty():
		_enter(Stage.HEIST)
	else:
		clock = checkpoint.clock
		shortcut = checkpoint.shortcut
		power_seat = checkpoint.power_seat
		canopy = power_seat >= 0
		spills = checkpoint.spills
		metres = LENGTH[0] + LENGTH[1] + LENGTH[2]
		_enter(Stage.SILVERBACK)
	_overlay(false)


func _overlay(active: bool) -> void:
	stopped = active
	SeatInput.pause_overlay_active = active
	SeatInput.clear_all_states()
	_actions.position.x = 182 if stage == Stage.HOME else 228
	_actions.size.x = 412 if stage == Stage.HOME else 504
	_actions.update_choices(active, stage == Stage.HOME)


func _pause(_seat := -1) -> void:
	if not SeatInput.reassign_mode and stage != Stage.HOME:
		_overlay(not stopped)


func _lost(_seat: int, _device: int) -> void:
	_overlay(true)


func _back(_seat: int, _device: int) -> void:
	_overlay(stage == Stage.HOME)


func _sign(copy: String) -> void:
	notice = copy
	notice_time = 1.35


func _enter(next: Stage) -> void:
	stage = next
	progress = 0
	age = 0
	hazard = -1
	windup = 0
	knocks = 0
	knock_time = 0
	stamp = -1
	fruit = -1
	returning = -1
	_next_hazard = 2.2
	_next_toss = 1.2
	if stage != Stage.HEIST:
		AudioEngine.play_synth("unlock")
	if stage == Stage.SILVERBACK:
		if not checkpoint.is_empty():
			_bookmark = checkpoint
			_sign("Back at the depot. The ring is on the truck.")
		elif Depot.record(self):
			_bookmark = Depot.read()
			_sign("Depot saved. Meet the Silverback!")
		else:
			_bookmark = {}
			_sign("Depot unavailable. Keep rolling!")
	if stage == Stage.LIFT:
		_sign("Ring recovered! Board the truck.")
	if stage == Stage.HOME:
		Depot.finish(_bookmark)
		_overlay(true)


func _physics_process(dt: float) -> void:
	if stopped:
		return
	clock += dt
	age += dt
	notice_time -= dt
	window = maxf(0, window - dt)
	var pace := 0.0
	for r in riders:
		_ride(r, dt)
		if stopped:
			return
		if r.recovery <= 0:
			var speed := clampf((r.x - 140) / 14.0, 0, 17)
			if r.dash > 0.83:
				speed += 12
			if r.on_belt:
				speed += 18
			pace = maxf(pace, speed)
	if stage < Stage.SILVERBACK:
		progress += pace * dt
		metres += pace * dt
		if riders.any(func(r): return r.on_belt):
			shortcut += dt
		if progress >= LENGTH[stage]:
			_enter((stage + 1) as Stage)
	elif stage == Stage.LIFT:
		metres += dt * 8
		gate = maxf(0.0, 102.0 * sin(age * 1.5))
		_signal_riders(dt)
	if (stage == Stage.CANOPY and not canopy) or stage == Stage.SILVERBACK:
		_toss(dt)
	if stage == Stage.HEIST or stage == Stage.CANOPY:
		_oranges(dt)
	elif stage == Stage.SORTING:
		_clerk(dt)


func _ride(r: Courier, dt: float) -> void:
	var pad := SeatInput.consume_seat_controls(r.seat)
	var axis := Input.get_axis("move_left", "move_right")
	var hover := Input.is_action_pressed("jump")
	var dash := Input.is_action_pressed("dash")
	var braking := Input.is_action_pressed("brake")
	var fire := (
		Input.is_action_pressed("shoot_right") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	)
	if r.seat == 1:
		axis = (
			float(Input.is_key_pressed(GameData.controls.keys[8]))
			- float(Input.is_key_pressed(GameData.controls.keys[7]))
		)
		hover = Input.is_key_pressed(GameData.controls.keys[9])
		dash = Input.is_key_pressed(GameData.controls.keys[10])
		braking = Input.is_key_pressed(GameData.controls.keys[11])
		fire = Input.is_key_pressed(GameData.controls.keys[12])
	var jump: bool = hover and not r.hop or pad.jump_just
	var burst: bool = dash and not r.wheelie or pad.dash_just
	r.hop = hover
	r.wheelie = dash
	hover = hover or pad.jump_held
	fire = fire or pad.fire_held
	r.reload -= dt
	r.dash -= dt
	r.recovery -= dt
	if r.boarded:
		if fire and not r.fire and knocks == 2:
			AudioEngine.play_synth("punch", 1.35, 1.35)
			_enter(Stage.HOME)
		r.fire = fire
		return
	if r.recovery > 0:
		return
	if burst and r.dash <= 0:
		r.dash = 1.1
		AudioEngine.play_synth("dash")
	var step := clampf(axis + pad.move_x, -1, 1) * 265
	if r.dash > 0.83:
		step = 620
	var limit := REACH
	if r.seat == 1 and stage < Stage.LIFT and r.dash <= 0.83:
		limit -= 96
	r.x = clampf(r.x + step * dt, 54, limit)
	var shelf := stage == Stage.CANOPY and canopy and r.x >= 240
	var floor_y := BELT if shelf and r.height >= BELT else 0.0
	hover = GameData.controls.hover(
		r.seat, jump, hover, r.height == floor_y, r.fuel <= 0 or braking or pad.brake_held
	)
	if r.height == floor_y:
		r.fuel = minf(1, r.fuel + dt)
		if jump:
			r.velocity = 620
			AudioEngine.play_synth("dash", 1.25, 1.25, -13)
	elif hover and r.velocity < 75 and r.fuel > 0:
		r.velocity = minf(120, r.velocity + dt * 1400)
		r.fuel = maxf(0, r.fuel - dt)
	r.velocity -= dt * 1100
	r.height = clampf(r.height + r.velocity * dt, floor_y, 252)
	if r.height == floor_y:
		r.velocity = 0
	r.on_belt = shelf and r.height == BELT
	if fire and r.reload <= 0:
		r.reload = 0.35
		_shoot(r)
	r.fire = fire
	if stage == Stage.SILVERBACK and window > 0 and r.dash > 0.83 and r.x > 490:
		stole = true
		_enter(Stage.LIFT)
	if stage == Stage.LIFT and age > 0.5 and r.x > 528 and r.height >= gate and r.velocity <= 0:
		r.boarded = true


func _signal_riders(dt: float) -> void:
	if not riders.all(func(r): return r.boarded):
		return
	knock_time += dt
	if knocks == 0 or (knocks == 1 and knock_time >= KNOCK_GAP):
		knock_time = 0
		knocks += 1
		notice_time = 0
		AudioEngine.play_synth("punch", 0.82, 0.82)


func _shoot(r: Courier) -> void:
	if fruit >= r.x - 28 and fruit < r.x + 205 and r.height < 80 and returning < 0:
		returning = r.seat
		AudioEngine.play_synth("banana_parry")
	elif stage == Stage.SILVERBACK:
		boss_hp -= 1
		AudioEngine.play_synth("punch", 1.1, 1.15, -16)
		if boss_hp <= 0:
			_enter(Stage.LIFT)


func _toss(dt: float) -> void:
	if fruit < 0:
		if age >= _next_toss and window <= 0:
			fruit = 670
			AudioEngine.play_synth("banana", 0.8, 0.8)
		return
	if returning >= 0:
		fruit += 530 * dt
		if fruit >= 706:
			if stage == Stage.CANOPY:
				power_seat = returning
				canopy = true
				_sign("P%d powered the canopy!" % [returning + 1])
			else:
				window = 1.5
			AudioEngine.play_synth("unlock")
			fruit = -1
			returning = -1
			_next_toss = age + 2
		return
	fruit -= (245 if stage == Stage.SILVERBACK else 160) * dt
	if stage == Stage.SILVERBACK:
		for r in riders:
			if absf(r.x - fruit) < 24 and r.height < 55 and r.recovery <= 0:
				_spill(r)
				fruit = -1
				break
	if fruit < 0:
		_next_toss = age + 1.1


func _spill(r: Courier) -> void:
	r.x = maxf(64, r.x - 165)
	r.recovery = 0.65
	r.dash = 0
	spills += 1
	AudioEngine.play_synth("punch")


func _oranges(dt: float) -> void:
	if windup > 0:
		windup = maxf(0, windup - dt)
		if windup == 0:
			hazard = 650
			AudioEngine.play_synth("punch", 1.4, 1.4, -13)
	elif hazard < 0 and age >= _next_hazard:
		windup = WINDUP
		_next_hazard = age + (3.6 if stage == Stage.HEIST else 2.6)
	if hazard >= 0:
		hazard -= 223 * dt
		for r in riders:
			if absf(hazard - r.x) < 32 and r.height < 46 and r.dash <= 0.83 and r.recovery <= 0:
				_spill(r)
				hazard = -1
				break


func _clerk(dt: float) -> void:
	if age >= _next_hazard:
		stamp = riders[roundi(age / 3) % riders.size()].x
		drop = 1.45
		_next_hazard = age + 3.0
		AudioEngine.play_synth("banana", 0.65, 0.65)
	if stamp < 0:
		return
	drop -= dt
	if drop <= 0:
		for r in riders:
			if absf(stamp - r.x) < 69 and r.dash <= 0.83 and r.recovery <= 0:
				_spill(r)
		stamp = -1
