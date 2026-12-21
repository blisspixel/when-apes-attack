extends Node2D

## A self-contained three-parcel relay. All positions use the 960 x 540 playfield.

signal return_to_menu

enum State { RUNNING, PAUSED, DELIVERED }
enum Trial { NORMAL, SWITCH, OPEN, TOY, HANDOFF, STEAL }

const Actions := preload("res://scripts/ui/arcade_actions.gd")
const Rider = preload("res://scripts/entities/player.gd")
const Battery = preload("res://scripts/modes/delivery_banana.gd")
const Plant = preload("res://scripts/modes/delivery_plant.gd")
const LOADS := 3
const DECK := 260.0
const FLOOR_Y := 460.0
const GAP := Rect2(300, DECK, 360, 25)
const SHELF := Rect2(416, 336, 128, 18)
const SHUTTER := Rect2(448, 0, 64, 288)
const SPILL := Rect2(422, 427, 116, 38)
const WEST := Vector2(88, DECK - 33)
const EAST := Vector2(872, DECK - 33)
const HANDOFF_CYCLE := 2.6
const HANDOFF_ON := 1.8
const LIFT_WIDTH := 92.0
const LIFT_HEIGHT := 16.0
const LIFT_LOW_Y := 446.0
const LIFT_HIGH_Y := DECK

var coop_mode := false
var riders: Array[Rider] = []
var carrier: Rider
var battery: Battery
var dispatch := EAST
var parcel := Vector2(223, DECK - 28)
var parcel_vel := Vector2.ZERO
var powered := false
var powered_by := -1
var credits: Array[Dictionary] = []
var delivered := 0
var charges := 0
var spills := 0
var passes := 0
var landings := 0
var last_thrower := -1
var elapsed := 0.0
var clock := 0.0

var trial := Trial.NORMAL
var best_score := 0
var state := State.RUNNING
var lift_powered := false
var lift_y := LIFT_LOW_Y
var steals := 0
var _actions: Actions

var _world: Node2D
var _gate: StaticBody2D
var _belt: StaticBody2D
var _shelf: StaticBody2D
var _lift: StaticBody2D
var _next_toss := 0.0
var _throw_lock := 0.0
var _brake_prev: Array[bool] = [false, false]
var _parcel_airborne := false
var _land_flash := 0.0
var _land_pos := Vector2.ZERO
var _parcel_squash := 0.0
var _belt_phase := 0.0
var _belt_grace: Array[float] = [0.0, 0.0]
var _belt_grace_dir: Array[float] = [0.0, 0.0]
var _previous_coop: bool
var _previous_weapon: String
var _previous_upgrades: Dictionary
var _previous_combo: int


func _ready() -> void:
	# Borrow the existing player controls with fixed stats and infinite base ammo.
	_previous_coop = GameData.coop_mode
	_previous_weapon = GameData.active_weapon
	_previous_upgrades = GameData.owned_upgrades
	_previous_combo = GameData.combo
	GameData.combo = 0
	GameData.coop_mode = coop_mode
	GameData.active_weapon = "pistol"
	GameData.owned_upgrades = {}
	SeatInput.register_gameplay_owner(self)
	SeatInput.seat_pause_pressed.connect(_toggle_pause)
	SeatInput.seat_controller_disconnected.connect(_disconnect_pad)
	SeatInput.seat_controller_reassigned.connect(_reconnected)
	AudioEngine.play_music("factory")
	add_child(Plant.new())
	_actions = Actions.new(
		308 + (56 if coop_mode else 0), _toggle_pause, _restart, return_to_menu.emit, _reconnected
	)
	add_child(_actions)
	_restart()


func _exit_tree() -> void:
	if SeatInput.seat_pause_pressed.is_connected(_toggle_pause):
		SeatInput.seat_pause_pressed.disconnect(_toggle_pause)
	if SeatInput.seat_controller_disconnected.is_connected(_disconnect_pad):
		SeatInput.seat_controller_disconnected.disconnect(_disconnect_pad)
	if SeatInput.seat_controller_reassigned.is_connected(_reconnected):
		SeatInput.seat_controller_reassigned.disconnect(_reconnected)
	SeatInput.unregister_gameplay_owner(self)
	GameData.coop_mode = _previous_coop
	GameData.active_weapon = _previous_weapon
	GameData.owned_upgrades = _previous_upgrades
	GameData.combo = _previous_combo


func _restart() -> void:
	if _world:
		_world.free()
		riders.clear()
	delivered = 0
	credits.clear()
	charges = 0
	spills = 0
	passes = 0
	landings = 0
	last_thrower = -1
	_throw_lock = 0.0
	_brake_prev = [false, false]
	_parcel_airborne = false
	_land_flash = 0.0
	_parcel_squash = 0.0
	_belt_phase = 0.0
	_belt_grace = [0.0, 0.0]
	_belt_grace_dir = [0.0, 0.0]
	lift_powered = false
	lift_y = LIFT_LOW_Y
	steals = 0
	elapsed = 0
	clock = 0
	dispatch = EAST
	carrier = null
	parcel = Vector2(223, DECK - 28)
	parcel_vel = Vector2.ZERO
	_land_pos = parcel
	_world = Node2D.new()
	add_child(_world)
	_platform(Rect2(0, 0, 960, 90))
	_platform(Rect2(0, DECK, GAP.position.x, 25), true)
	_platform(Rect2(GAP.end.x, DECK, 960 - GAP.end.x, 25), true)
	_platform(Rect2(0, FLOOR_Y, 960, 80))
	_gate = _platform(SHUTTER)
	_belt = _platform(GAP, true)
	_shelf = _platform(SHELF, true) if trial in [Trial.TOY, Trial.HANDOFF] else null
	_lift = (
		_platform(Rect2(_lift_x() - LIFT_WIDTH * 0.5, LIFT_LOW_Y, LIFT_WIDTH, LIFT_HEIGHT), true)
		if trial == Trial.STEAL
		else null
	)
	for seat in range(2 if coop_mode else 1):
		var rider := Rider.new()
		rider.player_id = seat
		rider.position = WEST + Vector2(70 * seat, 0)
		rider.stage_width = 960
		_world.add_child(rider)
		rider.set_process_unhandled_input(false)
		riders.append(rider)
	_reset_machine()
	_set_state(State.RUNNING)


func _platform(bounds: Rect2, one_way := false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = bounds.get_center()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = bounds.size
	shape.shape = rect
	shape.one_way_collision = one_way
	body.add_child(shape)
	_world.add_child(body)
	return body


func _lift_x() -> float:
	return 694.0 if dispatch == EAST else 266.0


func _reset_machine() -> void:
	powered = trial in [Trial.OPEN, Trial.TOY, Trial.HANDOFF, Trial.STEAL]
	powered_by = -1
	lift_powered = false
	lift_y = LIFT_LOW_Y
	_belt_phase = 0.0
	_belt.collision_layer = int(_belt_active())
	if _lift != null:
		_lift.position = Vector2(_lift_x(), lift_y + LIFT_HEIGHT * 0.5)
	if powered:
		_gate.collision_layer = 0
	_next_toss = clock + 0.25
	if is_instance_valid(battery):
		battery.queue_free()


func _belt_active() -> bool:
	if not powered:
		return false
	if trial == Trial.STEAL:
		return not lift_powered
	if trial == Trial.HANDOFF:
		return fmod(_belt_phase, HANDOFF_CYCLE) < HANDOFF_ON
	return true


func _belt_warning() -> bool:
	if trial != Trial.HANDOFF:
		return false
	var t := fmod(_belt_phase, HANDOFF_CYCLE)
	return t >= HANDOFF_ON - 0.45 and t < HANDOFF_ON


func shutter_closed() -> bool:
	return _gate.collision_layer != 0


func _power_belt(player_id: int) -> void:
	if trial == Trial.STEAL:
		lift_powered = not lift_powered
		powered_by = player_id
		charges += 1
		steals += 1
		_belt.collision_layer = int(_belt_active())
		AudioEngine.play_synth("unlock")
		var sock: Vector2 = battery.socket if is_instance_valid(battery) else Vector2(480.0, DECK - 45.0)
		var col: Color = Plant.GOLD if lift_powered else Plant.MINT
		Juice.spawn_shockwave(_world, sock, 100, col)
		Juice.spawn_floating_text(
			_world,
			Vector2(480.0, 170.0),
			"LIFT POWERED! BELT CUT!" if lift_powered else "BELT POWERED!",
			col,
			18
		)
		Juice.rumble_all(0.18, 0.24, 0.15)
		return
	powered = true
	powered_by = player_id
	charges += 1
	_gate.collision_layer = 0
	_belt.collision_layer = 1
	AudioEngine.play_synth("unlock")
	Juice.spawn_shockwave(_world, battery.socket, 100, Plant.MINT)
	Juice.rumble_all(0.18, 0.24, 0.15)


func _update_machine() -> void:
	if powered and trial != Trial.STEAL:
		return
	# Keep a descending shutter from trapping a partner on the previous belt.
	if not shutter_closed():
		for rider in riders:
			if SHUTTER.grow(33).has_point(rider.position):
				return
		if not powered:
			_gate.collision_layer = 1
	if clock >= _next_toss and not is_instance_valid(battery):
		battery = Battery.new()
		battery.socket = Vector2(415 if dispatch == EAST else 545, DECK - 45)
		battery.charged.connect(_power_belt)
		_world.add_child(battery)
		_next_toss = clock + 1.88
		AudioEngine.play_synth("punch", 1.35, 1.44, -13)


func _is_brake_held(seat: int) -> bool:
	if seat == 0:
		return Input.is_action_pressed("brake") or SeatInput.is_seat_brake_held(0)
	return Input.is_key_pressed(GameData.controls.keys[11]) or SeatInput.is_seat_brake_held(1)


func _toss_parcel(rider: Rider) -> void:
	carrier = null
	last_thrower = rider.player_id
	_throw_lock = 0.24
	_parcel_airborne = true
	parcel = rider.position + Vector2(rider.facing * 24.0, -24.0)
	parcel.x = clampf(parcel.x, 24.0, 936.0)
	parcel_vel = Vector2(rider.facing * 315.0, -295.0)
	AudioEngine.play_synth("dash", 1.3, 1.45, -10.0)
	Juice.spawn_burst(_world, parcel, Plant.GOLD, 8, 150.0, 260.0, 4.0)


func _step_parcel(delta: float) -> void:
	if not _parcel_airborne:
		if trial in [Trial.HANDOFF, Trial.STEAL] and absf(parcel.y - (DECK - 16.0)) < 2.0:
			if parcel.x > GAP.position.x and parcel.x < GAP.end.x:
				if _belt_active():
					parcel.x = clampf(parcel.x + signf(dispatch.x - 480.0) * 180.0 * delta, 24.0, 936.0)
				else:
					_parcel_airborne = true
		return
	var prev_y := parcel.y
	parcel_vel.y += 820.0 * delta
	parcel += parcel_vel * delta
	if parcel.x < 24.0:
		parcel.x = 24.0
		parcel_vel.x = absf(parcel_vel.x) * 0.6
	elif parcel.x > 936.0:
		parcel.x = 936.0
		parcel_vel.x = -absf(parcel_vel.x) * 0.6
	if parcel.y < 108.0:
		parcel.y = 108.0
		parcel_vel.y = absf(parcel_vel.y) * 0.4
	if parcel_vel.y > 0.0:
		var surfaces: Array[float] = []
		if parcel.x <= GAP.position.x or parcel.x >= GAP.end.x or _belt_active():
			surfaces.append(DECK - 16.0)
		if trial in [Trial.TOY, Trial.HANDOFF] and parcel.x >= SHELF.position.x and parcel.x <= SHELF.end.x:
			surfaces.append(SHELF.position.y - 16.0)
		if trial == Trial.STEAL and absf(parcel.x - _lift_x()) <= LIFT_WIDTH * 0.5:
			surfaces.append(lift_y - 16.0)
		surfaces.append(FLOOR_Y - 16.0)
		for surf_y in surfaces:
			if prev_y <= surf_y + 2.0 and parcel.y >= surf_y:
				parcel.y = surf_y
				_parcel_squash = 0.24
				_land_flash = 0.35
				_land_pos = parcel
				Juice.spawn_burst(_world, parcel + Vector2(0, 14), Plant.GOLD, 8, 120.0, 260.0, 3.5)
				AudioEngine.play_synth("punch", 0.78, 0.9, -11.0)
				parcel_vel.y = -parcel_vel.y * 0.36
				parcel_vel.x *= 0.68
				if absf(parcel_vel.y) < 55.0:
					parcel_vel = Vector2.ZERO
					_parcel_airborne = false
				break


func _physics_process(delta: float) -> void:
	if state != State.RUNNING:
		return
	clock += delta
	_throw_lock = maxf(0.0, _throw_lock - delta)
	_land_flash = maxf(0.0, _land_flash - delta)
	_parcel_squash = maxf(0.0, _parcel_squash - delta)
	if trial == Trial.HANDOFF:
		_belt_phase += delta
		_belt.collision_layer = int(_belt_active())
	elif trial == Trial.STEAL and _lift != null:
		var prev_lift_y := lift_y
		var target_y := LIFT_HIGH_Y if lift_powered else LIFT_LOW_Y
		lift_y = move_toward(lift_y, target_y, (240.0 if lift_powered else 170.0) * delta)
		var dy: float = lift_y - prev_lift_y
		_lift.position = Vector2(_lift_x(), lift_y + LIFT_HEIGHT * 0.5)
		if dy < 0.0:
			for rider in riders:
				if absf(rider.position.x - _lift_x()) <= LIFT_WIDTH * 0.5 + 16.0 and absf((rider.position.y + 33.0) - prev_lift_y) <= 14.0:
					rider.position.y += dy
	if trial != Trial.TOY and (elapsed > 0 or carrier or (powered and trial not in [Trial.OPEN, Trial.HANDOFF, Trial.STEAL])):
		elapsed += delta
	_update_machine()
	for rider in riders:
		if trial != Trial.TOY and elapsed == 0 and rider.velocity.length() > 5:
			elapsed = delta
		if _belt_active() and rider.is_on_floor() and GAP.has_point(rider.position + Vector2(0, 38)):
			var belt_dir: float = signf(dispatch.x - 480.0)
			rider.conveyor_push = belt_dir * 360.0
			if trial in [Trial.HANDOFF, Trial.STEAL]:
				_belt_grace[rider.player_id] = 0.12
				_belt_grace_dir[rider.player_id] = belt_dir
		elif trial in [Trial.HANDOFF, Trial.STEAL] and _belt_grace[rider.player_id] > 0.0:
			_belt_grace[rider.player_id] = maxf(0.0, _belt_grace[rider.player_id] - delta)
			rider.conveyor_push = _belt_grace_dir[rider.player_id] * 360.0
		if trial not in [Trial.TOY, Trial.HANDOFF, Trial.STEAL] and SPILL.has_point(rider.position + Vector2(0, 14)) and not rider.is_dashing:
			_rescue(rider)
		var brk := _is_brake_held(rider.player_id)
		var brk_just: bool = brk and not _brake_prev[rider.player_id]
		_brake_prev[rider.player_id] = brk
		if carrier == rider and brk_just and trial in [Trial.TOY, Trial.HANDOFF, Trial.STEAL]:
			_toss_parcel(rider)
		elif not carrier and rider.position.distance_to(parcel) < 48:
			if not (rider.player_id == last_thrower and _throw_lock > 0.0):
				carrier = rider
				_parcel_airborne = false
				parcel_vel = Vector2.ZERO
				if last_thrower >= 0 and rider.player_id != last_thrower:
					passes += 1
					AudioEngine.play_synth("banana_parry", 1.2, 1.32, -5.0)
					Juice.spawn_shockwave(_world, parcel, 78.0, Plant.MINT)
					Juice.spawn_floating_text(_world, parcel + Vector2(0, -36), "NICE PASS!", Plant.MINT, 17)
				else:
					AudioEngine.play_synth("banana")
					Juice.spawn_burst(_world, parcel, Plant.GOLD, 8)
				last_thrower = -1
	if carrier:
		parcel = carrier.position + Vector2(-carrier.facing * 46, -18)
		parcel.x = clampf(parcel.x, 22, 938)
		if carrier.position.distance_to(dispatch) <= 51:
			_deliver()
	else:
		_step_parcel(delta)
		if (last_thrower >= 0 or _parcel_airborne) and parcel.distance_to(dispatch) <= 56.0:
			_deliver()


func _rescue(rider: Rider) -> void:
	spills += 1
	elapsed += 2
	Juice.spawn_burst(_world, rider.position, Plant.CORAL, 22)
	rider.position = WEST if dispatch == EAST else EAST
	rider.velocity = Vector2.ZERO
	rider.jet_fuel = rider.max_jet_fuel
	AudioEngine.play_synth("splat")
	Juice.spawn_floating_text(_world, rider.position + Vector2(0, -60), "+2 SEC", Plant.CORAL)


func _deliver() -> void:
	# A pickup or a spill is still in transit. Only dispatch commits the pair.
	var deliverer := carrier.player_id if carrier else last_thrower
	credits.append({"power": powered_by, "delivery": deliverer})
	delivered += 1
	landings += 1
	_land_flash = 0.45
	_land_pos = dispatch
	_parcel_squash = 0.28
	_parcel_airborne = false
	parcel_vel = Vector2.ZERO
	last_thrower = -1
	Juice.spawn_burst(_world, dispatch, Plant.GOLD, 24)
	Juice.spawn_shockwave(_world, dispatch, 110.0, Plant.MINT)
	Juice.spawn_floating_text(_world, dispatch + Vector2(0, -52), "LANDED!", Plant.MINT, 20)
	Juice.rumble_all(0.22, 0.35, 0.16)
	AudioEngine.play_synth("stamp", 1.0, 1.0)
	if trial != Trial.TOY and delivered == LOADS:
		if trial == Trial.NORMAL:
			best_score = maxi(best_score, score())
		_set_state(State.DELIVERED)
		return
	# Either rider can claim the return parcel at the edge of the loading dock.
	parcel = dispatch.move_toward(Vector2(480, WEST.y), 114)
	carrier = null
	dispatch = WEST if dispatch == EAST else EAST
	_reset_machine()


func score() -> int:
	return delivered * 1000 + charges * 250 + maxi(0, 2000 - roundi(elapsed * 100))


func _set_state(next: State) -> void:
	state = next
	var stopped := state != State.RUNNING
	_world.process_mode = PROCESS_MODE_DISABLED if stopped else PROCESS_MODE_INHERIT
	SeatInput.pause_overlay_active = stopped
	_actions.update_choices(SeatInput.pause_overlay_active, state == State.DELIVERED)
	SeatInput.clear_all_states()


func _toggle_pause(_seat := -1) -> void:
	if state != State.DELIVERED and not SeatInput.reassign_mode:
		_set_state(State.RUNNING if state == State.PAUSED else State.PAUSED)


func _disconnect_pad(_seat: int, _device: int) -> void:
	_actions.hide()
	if state == State.RUNNING:
		_set_state(State.PAUSED)


func _reconnected(_seat: int, _device: int) -> void:
	_actions.update_choices(SeatInput.pause_overlay_active, state == State.DELIVERED)
	if state == State.PAUSED:
		_set_state(State.RUNNING)
