extends Node2D
## A standalone route through the dead letter office. No inventory or save writes.
signal return_to_menu

enum Stop { SCHOOL, FOREST, TRAM, CLERK, REVERSE, LIFT, SIGN, FLIGHT, HOME }

const Actions := preload("res://scripts/ui/arcade_actions.gd")
const View := preload("res://scripts/modes/post_view.gd")
const PADS := [250.0, 440.0, 620.0, 820.0]
const LEVELS := [0.0, 82.0, 164.0, 246.0]
const DROPS := [275.0, 710.0, 465.0]
const BOLTS := [185.0, 400.0, 615.0]
const CLUTCHES := [275.0, 685.0, 470.0]
const REACH := 74.0
const HEIGHTS := [84.0, 225.0, 125.0]
const GRAVITY := 1250.0
const SPEED := 315.0
const PERIOD := 3.2
const TOP := 7


class Rider:
	var seat: int
	var x: float
	var h := 0.0
	var vy := 0.0
	var deck := 0
	var jump := false
	var fire := false
	var stunned := 0.0
	var queued := 0.0
	var grace := 0.0
	var done := false
	var rings := 0
	var best := 0

	func _init(id: int) -> void:
		seat = id
		x = 145 - id * 76


var stamps_enabled := true
var parcels := 0
var overprints := 0
var rollers := [0, 0]
var belt_x := 0.0
var stripping := false
var pair := false
var riders: Array[Rider] = []
var stop := Stop.SCHOOL
var stopped := false
var clock := 0.0
var age := 0.0
var camera := 0.0
var stamp := -1
var signer := -1
var launches := 0
var assists := 0
var returns := 0
var misses := 0
var rescues := 0
var catches := 0
var cargo := 0
var lane := 0
var target := 0
var cycle := 0.0
var returned := false
var bolts := [false, false, false]
var note := ""
var note_time := 0.0
var _actions: Actions
var _old_pair: bool


func _ready() -> void:
	_old_pair = GameData.coop_mode
	GameData.coop_mode = pair
	SeatInput.register_gameplay_owner(self)
	SeatInput.seat_pause_pressed.connect(_pause)
	SeatInput.seat_controller_disconnected.connect(_lost)
	SeatInput.seat_controller_reassigned.connect(_back)
	AudioEngine.play_music("jungle")
	add_child(View.new())
	_actions = Actions.new(312, _pause, _restart, return_to_menu.emit, _back)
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
	clock = 0
	launches = 0
	assists = 0
	returns = 0
	misses = 0
	rescues = 0
	bolts.fill(false)
	parcels = 0
	overprints = 0
	rollers.fill(0)
	_enter(Stop.SCHOOL)
	_overlay(false)


func _overlay(active: bool) -> void:
	stopped = active
	SeatInput.pause_overlay_active = active
	SeatInput.clear_all_states()
	_actions.update_choices(active, stop == Stop.HOME)


func _pause(_seat := -1) -> void:
	if not SeatInput.reassign_mode and stop != Stop.HOME:
		_overlay(not stopped)


func _lost(_seat: int, _device: int) -> void:
	_overlay(true)


func _back(_seat: int, _device: int) -> void:
	_overlay(stop == Stop.HOME)


func _enter(next: Stop) -> void:
	stop = next
	cycle = 0
	age = 0
	camera = 0
	stamp = -1
	target = 0
	catches = 0
	lane = 0
	cargo = 0
	belt_x = 110
	stripping = false
	returned = false
	note_time = 0
	GameData.controls.clear()
	if stop != Stop.SCHOOL:
		AudioEngine.play_synth("unlock")
	if stop == Stop.HOME:
		_overlay(true)
		return
	riders.clear()
	for seat in 2 if pair else 1:
		var r := Rider.new(seat)
		if stop == Stop.FLIGHT:
			r.h = 160
			r.x = 205 - seat * 115
		riders.append(r)


func _notice(copy: String) -> void:
	note = copy
	note_time = 1.12
	AudioEngine.play_synth("stamp", 0.95, 1.1, -9)


func _physics_process(dt: float) -> void:
	if stopped:
		return
	clock += dt
	age += dt
	note_time -= dt
	for r in riders:
		if not r.done:
			_ride(r, dt)
		elif stop == Stop.LIFT:
			r.x = lift_x(TOP, age)
	match stop:
		Stop.FOREST:
			_forest(dt)
		Stop.TRAM:
			_tram()
		Stop.CLERK:
			_sort(dt)
		Stop.REVERSE:
			_reverse(dt)
		Stop.LIFT:
			_follow(dt)
		Stop.FLIGHT:
			_flight(dt)
	if riders.all(func(r): return r.done):
		_enter((stop + 1) as Stop)


func _ride(r: Rider, dt: float) -> void:
	var pad := SeatInput.consume_seat_controls(r.seat)
	var axis := Input.get_axis("move_left", "move_right")
	var up := Input.is_action_pressed("jump")
	var fire := (
		Input.is_action_pressed("shoot_right") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	)
	var brake := Input.is_action_pressed("brake")
	if r.seat == 1:
		var keys: Array = GameData.controls.keys
		axis = float(Input.is_key_pressed(keys[8])) - float(Input.is_key_pressed(keys[7]))
		up = Input.is_key_pressed(keys[9])
		fire = Input.is_key_pressed(keys[12])
		brake = Input.is_key_pressed(keys[11])
	fire = fire or pad.fire_held
	var jump: bool = up and not r.jump or pad.jump_just
	var use := fire and not r.fire
	r.jump = up
	r.fire = fire
	r.stunned = maxf(0, r.stunned - dt)
	if r.stunned > 0:
		return
	if stop == Stop.FLIGHT:
		var thrust := GameData.controls.hover(
			r.seat, jump, up or pad.jump_held, false, brake or pad.brake_held
		)
		if brake or pad.brake_held:
			thrust = false
		r.vy = move_toward(r.vy, 220.0 if thrust else -220.0, 1300 * dt)
		r.h = clampf(r.h + r.vy * dt, 12, 294)
		return
	var direction := clampf(axis + pad.move_x, -1, 1)
	if stop == Stop.LIFT and r.deck > 0:
		r.x += lift_x(r.deck, age) - lift_x(r.deck, age - dt)
	r.x = clampf(r.x + direction * SPEED * dt, 42, 918)
	if use:
		_punch(r)
	# Buffer a tap just before landing and allow a jump just after leaving an edge.
	r.queued = 0.13 if jump else maxf(0, r.queued - dt)
	r.grace = 0.10 if r.deck >= 0 else maxf(0, r.grace - dt)
	if r.queued > 0 and r.grace > 0:
		var launch := stamp >= 0 and pad_at(r) == stamp
		if launch:
			launches += 1
			if signer != r.seat:
				assists += 1
			_notice("Special handling!")
		r.vy = 755 if launch else 525
		r.queued = 0
		r.grace = 0
		AudioEngine.play_synth("dash", 1.25, 1.25, -15)
	_step(r, dt)
	if stop in [Stop.SCHOOL, Stop.CLERK]:
		r.done = r.deck == 3 and r.x >= 844
	elif stop == Stop.SIGN:
		r.done = bolts.all(func(b): return b) and r.x >= 853


func pad_at(r: Rider) -> int:
	if r.deck >= 0 and r.deck < 3 and absf(r.x - PADS[r.deck]) <= 73:
		return r.deck
	return -1


func _punch(r: Rider) -> void:
	if stop == Stop.REVERSE:
		_engage(r)
		return
	if stop == Stop.SIGN:
		for i in 3:
			if absf(r.x - BOLTS[i]) <= 75 and not bolts[i]:
				bolts[i] = true
				_notice("Loose!   %d / 3" % bolts.count(true))
				return
	if not stamps_enabled or stop not in [Stop.SCHOOL, Stop.CLERK]:
		return
	var pad := pad_at(r)
	if pad < 0:
		_notice("Roll onto a numbered crate first.")
		return
	stamp = pad
	signer = r.seat
	_notice("P%d stamped crate %d" % [r.seat + 1, pad + 1])
	for other in riders:
		if other.stunned > 0 and pad_at(other) == pad:
			other.stunned = 0
			rescues += 1
			_notice("Partner released!")


func lift_x(level: int, t: float) -> float:
	# A three-stop switchback. The Warden moves alternate decks in opposition.
	return [0, 275, 473, 671, 473, 275, 473, 671][level] + sin(t * 1.4 + level * PI) * 38


func _step(r: Rider, dt: float) -> void:
	var old := r.h
	r.vy -= GRAVITY * dt
	r.h += r.vy * dt
	r.deck = -1
	var floor_h := 0.0
	if stop == Stop.SIGN and false not in bolts:
		floor_h = clampf((r.x - 320) * 0.31, 0, 176)
	if r.h <= floor_h or (stop == Stop.SIGN and old <= floor_h + 2 and r.vy <= 0):
		r.h = floor_h
		r.vy = 0
		r.deck = 0
	if r.vy > 0:
		return
	if stop == Stop.LIFT:
		for i in range(TOP, 0, -1):
			if _land(r, old, i, 82 * i, lift_x(i, age), 109):
				r.best = maxi(r.best, i)
				r.done = i == TOP
				break
		if r.h < camera - 24:
			r.deck = maxi(1, roundi(camera / 82))
			r.x = lift_x(r.deck, age)
			r.h = 82 * r.deck
			r.vy = 0
			_notice("Safety net")
	elif stop in [Stop.SCHOOL, Stop.CLERK]:
		for i in [3, 2, 1]:
			if _land(r, old, i, LEVELS[i], PADS[i], 102 if i == 3 else 89):
				break


func _land(r: Rider, old: float, i: int, h: float, x: float, w: float) -> bool:
	if old < h or r.h > h or absf(r.x - x) > w:
		return false
	r.h = h
	r.vy = 0
	r.deck = i
	return true


func _follow(dt: float) -> void:
	var lead := 0
	for r in riders:
		lead = maxi(lead, r.best)
	camera = move_toward(camera, maxf(0, lead * 82 - 170), dt * 120)


func parcel_h() -> float:
	return 330.0 - 320.0 * pow(cycle / 2.05, 2)


func _forest(dt: float) -> void:
	cycle += dt
	if parcel_h() > 64:
		return
	for r in riders:
		if absf(r.x - DROPS[lane]) <= 69:
			catches += 1
			_notice("Manifest caught   %d / 3" % catches)
			break
	if catches >= 3:
		_enter(Stop.TRAM)
		return
	lane = (lane + 1) % 3
	cycle = 0


func tram_x() -> float:
	return 480 + 330 * cos(age * 1.15)


func _tram() -> void:
	for r in riders:
		if absf(r.x - tram_x()) < 76 and r.h > 76 and r.rings == 0:
			r.rings = 1
			cargo += 1
			_notice("P%d handed over the route" % (r.seat + 1))
	if cargo == riders.size():
		_enter(Stop.CLERK)


func _sort(dt: float) -> void:
	var before := cycle
	cycle += dt
	if before < 2.2 and cycle >= 2.2:
		returned = stamp == target
		if returned:
			returns += 1
			_notice("Return to sender!")
		else:
			misses += 1
			AudioEngine.play_synth("punch")
			for r in riders:
				if pad_at(r) == target:
					r.stunned = 1.6
	if cycle >= PERIOD:
		cycle = 0
		returned = false
		target = (target + 1) % 3


func in_clutch(x: float) -> bool:
	return parcels < CLUTCHES.size() and absf(x - CLUTCHES[parcels]) <= REACH


func _engage(r: Rider) -> void:
	if stripping:
		return
	if not in_clutch(r.x):
		_notice("Move to clutch %d first." % (parcels + 1))
	elif not in_clutch(belt_x):
		_notice("Wait until the parcel is inside the brackets.")
	else:
		stripping = true
		rollers[r.seat] += 1
		_notice("P%d reversed 336. Off comes the King's name!" % (r.seat + 1))


func _reverse(dt: float) -> void:
	# A reversed parcel must reach the lift before the next clutch can engage.
	# Two players pressing on the same tick still transfer just one parcel.
	cycle += dt
	if stripping:
		belt_x -= 430 * dt
		if belt_x <= 94:
			parcels += 1
			if parcels == 3:
				_enter(Stop.LIFT)
				return
			AudioEngine.play_synth("unlock")
			stripping = false
			cycle = 0
			belt_x = 110
	elif cycle >= 0.9:
		belt_x += 225 * dt
		if belt_x > 870:
			overprints += 1
			_notice("Signed again. Same parcel, another pass.")
			belt_x = 110
			cycle = 0


func gate_x() -> float:
	return 950 - 405 * cycle


func _flight(dt: float) -> void:
	cycle += dt
	if cycle >= 2.4:
		cycle = 0
	for r in riders:
		var previous := gate_x() + 405 * dt
		if r.done or gate_x() > r.x or previous <= r.x:
			continue
		if absf(HEIGHTS[r.rings] - r.h) <= 49:
			r.rings += 1
			r.done = r.rings == 3
			_notice("P%d   /   %d of 3 beacons" % [r.seat + 1, r.rings])
