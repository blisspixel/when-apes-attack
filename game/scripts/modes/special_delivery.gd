extends Node2D

## A self-contained three-parcel relay. All positions use the 960 x 540 playfield.

signal return_to_menu

enum State { RUNNING, PAUSED, DELIVERED }

const Rider = preload("res://scripts/entities/player.gd")
const Battery = preload("res://scripts/modes/delivery_banana.gd")
const Plant = preload("res://scripts/modes/delivery_plant.gd")
const LOADS := 3
const DECK := 260.0
const FLOOR_Y := 460.0
const GAP := Rect2(300, DECK, 360, 25)
const SHUTTER := Rect2(448, 0, 64, 288)
const SPILL := Rect2(422, 427, 116, 38)
const WEST := Vector2(88, DECK - 33)
const EAST := Vector2(872, DECK - 33)

var coop_mode := false
var riders: Array[Rider] = []
var carrier: Rider
var battery: Battery
var dispatch := EAST
var parcel := Vector2(223, DECK - 28)
var powered := false
var powered_by := -1
var credits: Array[Dictionary] = []
var delivered := 0
var charges := 0
var spills := 0
var elapsed := 0.0
var clock := 0.0
var best_score := 0
var state := State.RUNNING
var selected := 0

var _world: Node2D
var _gate: StaticBody2D
var _belt: StaticBody2D
var _next_toss := 0.0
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
	_restart()


func _exit_tree() -> void:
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
	elapsed = 0
	clock = 0
	dispatch = EAST
	carrier = null
	parcel = Vector2(223, DECK - 28)
	_world = Node2D.new()
	add_child(_world)
	_platform(Rect2(0, 0, 960, 90))
	_platform(Rect2(0, DECK, GAP.position.x, 25), true)
	_platform(Rect2(GAP.end.x, DECK, 960 - GAP.end.x, 25), true)
	_platform(Rect2(0, FLOOR_Y, 960, 80))
	_gate = _platform(SHUTTER)
	_belt = _platform(GAP, true)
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


func _reset_machine() -> void:
	powered = false
	powered_by = -1
	_belt.collision_layer = 0
	_next_toss = clock + 0.25
	if is_instance_valid(battery):
		battery.queue_free()


func shutter_closed() -> bool:
	return _gate.collision_layer != 0


func _power_belt(player_id: int) -> void:
	powered = true
	powered_by = player_id
	charges += 1
	_gate.collision_layer = 0
	_belt.collision_layer = 1
	AudioEngine.play_synth("unlock")
	Juice.spawn_shockwave(_world, battery.socket, 100, Plant.MINT)
	Juice.rumble_all(0.18, 0.24, 0.15)


func _update_machine() -> void:
	if powered:
		return
	# Keep a descending shutter from trapping a partner on the previous belt.
	if not shutter_closed():
		for rider in riders:
			if SHUTTER.grow(33).has_point(rider.position):
				return
		_gate.collision_layer = 1
	if clock >= _next_toss and not is_instance_valid(battery):
		battery = Battery.new()
		battery.socket = Vector2(415 if dispatch == EAST else 545, DECK - 45)
		battery.charged.connect(_power_belt)
		_world.add_child(battery)
		_next_toss = clock + 1.88
		AudioEngine.play_synth("punch", 1.35, 1.44, -13)


func _physics_process(delta: float) -> void:
	if state != State.RUNNING:
		return
	clock += delta
	if elapsed > 0 or carrier or powered:
		elapsed += delta
	_update_machine()
	for rider in riders:
		if elapsed == 0 and rider.velocity.length() > 5:
			elapsed = delta
		if powered and rider.is_on_floor() and GAP.has_point(rider.position + Vector2(0, 38)):
			rider.conveyor_push = signf(dispatch.x - 480) * 360
		if SPILL.has_point(rider.position + Vector2(0, 14)) and not rider.is_dashing:
			_rescue(rider)
		if not carrier and rider.position.distance_to(parcel) < 48:
			carrier = rider
			AudioEngine.play_synth("banana")
			Juice.spawn_burst(_world, parcel, Plant.GOLD, 8)
	if carrier:
		parcel = carrier.position + Vector2(-carrier.facing * 46, -18)
		parcel.x = clampf(parcel.x, 22, 938)
		if carrier.position.distance_to(dispatch) <= 51:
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
	credits.append({"power": powered_by, "delivery": carrier.player_id})
	delivered += 1
	Juice.spawn_burst(_world, dispatch, Plant.GOLD, 24)
	Juice.rumble_all(0.22, 0.35, 0.16)
	AudioEngine.play_synth("unlock", 1.1, 1.3)
	if delivered == LOADS:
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
	selected = 0
	var stopped := state != State.RUNNING
	_world.process_mode = PROCESS_MODE_DISABLED if stopped else PROCESS_MODE_INHERIT
	SeatInput.pause_overlay_active = stopped
	SeatInput.clear_all_states()


func _toggle_pause(_seat := -1) -> void:
	if state != State.DELIVERED and not SeatInput.reassign_mode:
		_set_state(State.RUNNING if state == State.PAUSED else State.PAUSED)


func _disconnect_pad(_seat: int, _device: int) -> void:
	if state == State.RUNNING:
		_set_state(State.PAUSED)


func _reconnected(_seat: int, _device: int) -> void:
	if state == State.PAUSED:
		_set_state(State.RUNNING)


func choices() -> Array:
	if state == State.DELIVERED:
		return ["RETRY", "MENU"]
	return ["RESUME", "RETRY", "MENU"]


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if SeatInput.reassign_mode:
		if event.is_action_pressed("ui_accept"):
			SeatInput.resolve_disconnect_continue_keyboard()
			_reconnected(-1, -1)
	elif event is InputEventKey and event.keycode in [KEY_ESCAPE, KEY_P]:
		if state == State.DELIVERED:
			return_to_menu.emit()
		else:
			_toggle_pause()
	elif state == State.RUNNING:
		return
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		selected = posmod(selected - 1, choices().size())
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		selected = posmod(selected + 1, choices().size())
	elif event.is_action_pressed("ui_accept"):
		match choices()[selected]:
			"RESUME": _toggle_pause()
			"RETRY": _restart()
			"MENU": return_to_menu.emit()
	else:
		return
	get_viewport().set_input_as_handled()
