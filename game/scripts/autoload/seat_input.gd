extends Node

## Per-seat controller ownership registry & isolated joypad router (Issue #5).
## Supports arbitrary non-0/1 device IDs, strict wrong-seat isolation across
## gameplay and pause/modal overlays, clean controller disconnect/reassign flow,
## and shared keyboard preservation for both P1 and P2.

signal seat_assignment_changed(seat: int, device_id: int)
signal seat_weapon_cycled(seat: int, dir: int)
signal seat_pause_pressed(seat: int)
signal seat_controller_disconnected(seat: int, device_id: int)
signal seat_controller_reassigned(seat: int, new_device_id: int)
signal reassign_wrong_seat_attempt(target_seat: int, owner_seat: int, device_id: int)

const SEAT_COUNT := 2
const MOVE_ZONES := [0.12, 0.22, 0.35]
const AIM_ZONES := [0.2, 0.35, 0.48]
const TRIGGER_THRESHOLD := 0.35

const CLAIM_BUTTONS: Array[int] = [
	JOY_BUTTON_A,
	JOY_BUTTON_B,
	JOY_BUTTON_X,
	JOY_BUTTON_Y,
	JOY_BUTTON_START,
	JOY_BUTTON_LEFT_SHOULDER,
	JOY_BUTTON_RIGHT_SHOULDER,
]

## Explicit per-seat controller ownership: index 0 = P1, index 1 = P2 (-1 = keyboard / unassigned).
var seat_devices: Array[int] = [-1, -1]

var gameplay_active: bool = false
var pause_overlay_active: bool = false
var modal_overlay_active: bool = false
var reassign_mode: bool = false
var disconnected_seat: int = -1
var disconnected_device_id: int = -1

var last_pause_seat: int = -1
var last_pause_device: int = -1

var _gameplay_owner: Node = null
var _seat_states: Array[Dictionary] = []
# Match the precision of native stick events at the exact threshold.
var _move_edges := PackedFloat32Array(MOVE_ZONES)
var _aim_edges := PackedFloat32Array(AIM_ZONES)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_seat_states.clear()
	for _i in range(SEAT_COUNT):
		_seat_states.append(_make_empty_state())
	_ensure_gamepad_ui_accept()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_auto_assign_connected_joypads()


func _ensure_gamepad_ui_accept() -> void:
	for ev in InputMap.action_get_events("ui_accept"):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == JOY_BUTTON_A:
			return
	var joy_a := InputEventJoypadButton.new()
	joy_a.device = -1
	joy_a.button_index = JOY_BUTTON_A
	InputMap.action_add_event("ui_accept", joy_a)


func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.disconnect(_on_joy_connection_changed)


func _make_empty_state() -> Dictionary:
	return {
		"left_x": 0.0,
		"left_y": 0.0,
		"right_x": 0.0,
		"right_y": 0.0,
		"trigger_lt": 0.0,
		"trigger_rt": 0.0,
		"fire_btn": false,
		"dpad_left": false,
		"dpad_right": false,
		"jump_btn": false,
		"dash_lb": false,
		"brake_btn": false,
		"jump_just": false,
		"dash_just": false,
	}


func _auto_assign_connected_joypads() -> void:
	var pads := Input.get_connected_joypads()
	pads.sort()
	for dev in pads:
		if get_device_seat(dev) != -1:
			continue
		for seat in range(SEAT_COUNT):
			if seat_devices[seat] == -1:
				assign_seat_device(seat, dev, false)
				break


func assign_seat_device(seat: int, device_id: int, allow_steal: bool = false) -> bool:
	if seat < 0 or seat >= SEAT_COUNT:
		return false
	if device_id < 0:
		unassign_seat(seat)
		return true
	var existing_seat := get_device_seat(device_id)
	if existing_seat != -1 and existing_seat != seat:
		if not allow_steal:
			return false
		seat_devices[existing_seat] = -1
		clear_seat_state(existing_seat)
		seat_assignment_changed.emit(existing_seat, -1)
	if seat_devices[seat] != device_id:
		seat_devices[seat] = device_id
		clear_seat_state(seat)
		seat_assignment_changed.emit(seat, device_id)
	return true


func unassign_seat(seat: int) -> void:
	if seat < 0 or seat >= SEAT_COUNT:
		return
	var changed := seat_devices[seat] != -1
	seat_devices[seat] = -1
	clear_seat_state(seat)
	if changed:
		seat_assignment_changed.emit(seat, -1)


func get_seat_device(seat: int) -> int:
	if seat < 0 or seat >= SEAT_COUNT:
		return -1
	return seat_devices[seat]


func get_device_seat(device_id: int) -> int:
	if device_id < 0:
		return -1
	for seat in range(SEAT_COUNT):
		if seat_devices[seat] == device_id:
			return seat
	return -1


func is_seat_using_gamepad(seat: int) -> bool:
	return get_seat_device(seat) >= 0


func is_seat_active(seat: int) -> bool:
	if seat == 0:
		return true
	if seat == 1:
		return GameData.coop_mode
	return false


func is_device_active_for_current_mode(device_id: int) -> bool:
	var seat := get_device_seat(device_id)
	if seat == -1:
		return false
	return is_seat_active(seat)


func get_active_seat_devices() -> Array[int]:
	var result: Array[int] = []
	for seat in range(SEAT_COUNT):
		if is_seat_active(seat) and seat_devices[seat] >= 0:
			result.append(seat_devices[seat])
	return result


func get_seat_owner_label(seat: int) -> String:
	var dev := get_seat_device(seat)
	if dev >= 0:
		return "PAD #%d" % dev
	if reassign_mode and disconnected_seat == seat:
		return "DISCONNECTED"
	return "KEYBOARD"


func get_ownership_summary() -> String:
	if GameData.coop_mode:
		return "P1: %s · P2: %s" % [get_seat_owner_label(0), get_seat_owner_label(1)]
	return "P1: %s" % get_seat_owner_label(0)


func set_pause_actor(seat: int, device_id: int) -> void:
	last_pause_seat = seat
	last_pause_device = device_id


func get_pause_actor_label() -> String:
	if last_pause_seat >= 0:
		if last_pause_device >= 0:
			return "PAUSED BY P%d (PAD #%d)" % [last_pause_seat + 1, last_pause_device]
		return "PAUSED BY P%d" % (last_pause_seat + 1)
	return "PAUSED BY KEYBOARD"


func register_gameplay_owner(owner: Node) -> void:
	_gameplay_owner = owner
	gameplay_active = true
	pause_overlay_active = false
	modal_overlay_active = false
	reassign_mode = false
	disconnected_seat = -1
	disconnected_device_id = -1
	clear_all_states()


func unregister_gameplay_owner(owner: Node) -> void:
	if _gameplay_owner == owner:
		_gameplay_owner = null
		gameplay_active = false
		pause_overlay_active = false
		modal_overlay_active = false
		reassign_mode = false
		disconnected_seat = -1
		disconnected_device_id = -1
		clear_all_states()


func resolve_disconnect_continue_keyboard() -> void:
	reassign_mode = false
	disconnected_seat = -1
	disconnected_device_id = -1
	clear_all_states()


func cancel_disconnect_prompt() -> void:
	reassign_mode = false
	disconnected_seat = -1
	disconnected_device_id = -1
	clear_all_states()


func clear_seat_state(seat: int) -> void:
	if seat < 0 or seat >= _seat_states.size():
		return
	_seat_states[seat] = _make_empty_state()


func clear_all_states() -> void:
	GameData.controls.clear()
	for seat in range(_seat_states.size()):
		_seat_states[seat] = _make_empty_state()


func consume_seat_controls(seat: int) -> Dictionary:
	if seat < 0 or seat >= _seat_states.size() or seat_devices[seat] < 0:
		return {
			"move_x": 0.0,
			"aim_vec": Vector2.ZERO,
			"jump_just": false,
			"jump_held": false,
			"dash_just": false,
			"dash_held": false,
			"brake_held": false,
			"fire_held": false,
		}
	var st: Dictionary = _seat_states[seat]
	var out := {
		"move_x": _compute_move_x(st),
		"aim_vec": _compute_aim_vec(st),
		"jump_just": bool(st["jump_just"]),
		"jump_held": bool(st["jump_btn"]),
		"dash_just": bool(st["dash_just"]),
		"dash_held": _compute_dash_held(st),
		"brake_held": bool(st["brake_btn"]),
		"fire_held": _compute_fire_held(st),
	}
	st["jump_just"] = false
	st["dash_just"] = false
	return out


func get_seat_move_x(seat: int) -> float:
	if seat < 0 or seat >= _seat_states.size() or seat_devices[seat] < 0:
		return 0.0
	return _compute_move_x(_seat_states[seat])


func get_seat_aim_vec(seat: int) -> Vector2:
	if seat < 0 or seat >= _seat_states.size() or seat_devices[seat] < 0:
		return Vector2.ZERO
	return _compute_aim_vec(_seat_states[seat])


func is_seat_jump_held(seat: int) -> bool:
	if seat < 0 or seat >= _seat_states.size() or seat_devices[seat] < 0:
		return false
	return bool(_seat_states[seat]["jump_btn"])


func is_seat_dash_held(seat: int) -> bool:
	if seat < 0 or seat >= _seat_states.size() or seat_devices[seat] < 0:
		return false
	return _compute_dash_held(_seat_states[seat])


func is_seat_brake_held(seat: int) -> bool:
	if seat < 0 or seat >= _seat_states.size() or seat_devices[seat] < 0:
		return false
	return bool(_seat_states[seat]["brake_btn"])


func is_seat_fire_held(seat: int) -> bool:
	if seat < 0 or seat >= _seat_states.size() or seat_devices[seat] < 0:
		return false
	return _compute_fire_held(_seat_states[seat])


func is_event_allowed_for_device_indicator(event: InputEvent) -> bool:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return false
	if reassign_mode:
		return false
	if gameplay_active:
		return is_device_active_for_current_mode(event.device)
	return true


func axis_sample(axis: int, value: float) -> float:
	if not is_finite(value):
		return 0.0
	var trigger := axis == JOY_AXIS_TRIGGER_LEFT or axis == JOY_AXIS_TRIGGER_RIGHT
	return clampf(value, 0.0 if trigger else -1.0, 1.0)


func filter_move(x: float, profile: int) -> float:
	return x if absf(x) >= _move_edges[profile] else 0.0


func filter_aim(stick: Vector2, profile: int) -> Vector2:
	return stick if stick.length() > _aim_edges[profile] else Vector2.ZERO


func trigger_down(value: float) -> bool:
	return value > TRIGGER_THRESHOLD


# Keep any drift already seen at the title visible on entry to Controls.
func seat_axes(seat: int) -> Array:
	var st := _seat_states[seat]
	return [st.left_x, st.left_y, st.right_x, st.right_y, st.trigger_lt, st.trigger_rt]


func track_menu_motion(event: InputEventJoypadMotion) -> void:
	var seat := get_device_seat(event.device)
	if seat >= 0 and not gameplay_active:
		_apply_seat_motion(seat, event.axis, event.axis_value, false)


func _compute_move_x(st: Dictionary) -> float:
	var dl := bool(st["dpad_left"])
	var dr := bool(st["dpad_right"])
	if dl and not dr:
		return -1.0
	if dr and not dl:
		return 1.0
	return filter_move(float(st["left_x"]), GameData.stick_profile)


func _compute_aim_vec(st: Dictionary) -> Vector2:
	var aim := Vector2(float(st["right_x"]), float(st["right_y"]))
	return filter_aim(aim, GameData.stick_profile)


func _compute_dash_held(st: Dictionary) -> bool:
	return bool(st["dash_lb"]) or trigger_down(float(st["trigger_lt"]))


func _compute_fire_held(st: Dictionary) -> bool:
	var aim := _compute_aim_vec(st)
	return aim != Vector2.ZERO or st.fire_btn or trigger_down(float(st["trigger_rt"]))


func _on_joy_connection_changed(device_id: int, connected: bool) -> void:
	if connected:
		if reassign_mode:
			return
		if get_device_seat(device_id) == -1:
			for seat in range(SEAT_COUNT):
				if seat_devices[seat] == -1:
					assign_seat_device(seat, device_id, false)
					break
		return

	var seat := get_device_seat(device_id)
	if seat == -1:
		return

	seat_devices[seat] = -1
	clear_seat_state(seat)
	seat_assignment_changed.emit(seat, -1)

	if gameplay_active and is_seat_active(seat) and not modal_overlay_active:
		disconnected_seat = seat
		disconnected_device_id = device_id
		reassign_mode = true
		clear_all_states()
		seat_controller_disconnected.emit(seat, device_id)


func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return

	var dev: int = event.device
	var seat := get_device_seat(dev)

	# 1) Controller Disconnected — Join / Reassign Prompt Mode
	if reassign_mode:
		get_viewport().set_input_as_handled()
		if event is InputEventJoypadButton and event.pressed and not event.is_echo():
			if event.button_index in CLAIM_BUTTONS:
				if seat == -1:
					var target_seat := disconnected_seat
					reassign_mode = false
					disconnected_seat = -1
					disconnected_device_id = -1
					assign_seat_device(target_seat, dev, false)
					clear_all_states()
					GameData.set_using_gamepad(true)
					seat_controller_reassigned.emit(target_seat, dev)
				else:
					reassign_wrong_seat_attempt.emit(disconnected_seat, seat, dev)
		return

	# 2) Outside Deluxe Gameplay (Title Menu / Settings / Stage Select / 2000 OG Museum)
	if not gameplay_active:
		if seat != -1:
			if event is InputEventJoypadButton:
				_apply_seat_button(seat, event.button_index, event.pressed)
			else:
				track_menu_motion(event)
		return

	# 3) Strict wrong-seat isolation during gameplay, pause, or modal overlays!
	if seat == -1 or not is_seat_active(seat):
		get_viewport().set_input_as_handled()
		return

	# Valid active seat joypad activity updates the HUD/menu input indicator
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.35):
		GameData.set_using_gamepad(true)

	var button := -1
	if event is InputEventJoypadButton:
		button = GameData.controls.logical_button(event.button_index)

	# 4) Pause Menu Active — allow START unpause & ui_* focus nav ONLY from assigned active seats
	if pause_overlay_active:
		if event is InputEventJoypadButton:
			if not event.pressed:
				_apply_seat_button_release(seat, button)
			if button == JOY_BUTTON_START and event.button_index not in [
				JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT
			]:
				get_viewport().set_input_as_handled()
				if event.pressed and not event.is_echo():
					clear_all_states()
					seat_pause_pressed.emit(seat)
				return
			if event.button_index in [
				JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN,
				JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT,
			]:
				return
			get_viewport().set_input_as_handled()
			return
		# InputEventJoypadMotion while paused: allow left stick for UI navigation, consume right stick/triggers
		if event.axis == JOY_AXIS_LEFT_X or event.axis == JOY_AXIS_LEFT_Y:
			return
		get_viewport().set_input_as_handled()
		return

	# 5) Modal Overlay Active (Cutscene / Shop / Game Over / Victory) — block START & weapon cycle, let UI/cutscene read assigned seats
	if modal_overlay_active:
		if event is InputEventJoypadButton:
			if not event.pressed:
				_apply_seat_button_release(seat, button)
			if event.button_index == JOY_BUTTON_START:
				get_viewport().set_input_as_handled()
		return

	# 6) Active Unpaused Gameplay
	if get_tree().paused:
		return

	if event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if button == JOY_BUTTON_START:
			if event.pressed and not event.is_echo():
				seat_pause_pressed.emit(seat)
			return
		if button in [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_Y]:
			if event.pressed and not event.is_echo():
				seat_weapon_cycled.emit(seat, 1)
			return
		if button == JOY_BUTTON_X:
			if event.pressed and not event.is_echo():
				seat_weapon_cycled.emit(seat, -1)
			return
		_apply_seat_button(seat, button, event.pressed)
		return

	# InputEventJoypadMotion during active gameplay
	_apply_seat_motion(seat, event.axis, event.axis_value)
	get_viewport().set_input_as_handled()


func _apply_seat_button(seat: int, button_index: int, pressed: bool) -> void:
	var st: Dictionary = _seat_states[seat]
	match button_index:
		JOY_BUTTON_RIGHT_STICK:
			st.fire_btn = pressed
		JOY_BUTTON_DPAD_LEFT:
			st["dpad_left"] = pressed
		JOY_BUTTON_DPAD_RIGHT:
			st["dpad_right"] = pressed
		JOY_BUTTON_A:
			if pressed and not bool(st["jump_btn"]):
				st["jump_just"] = true
			st["jump_btn"] = pressed
		JOY_BUTTON_B:
			st["brake_btn"] = pressed
		JOY_BUTTON_LEFT_SHOULDER:
			if pressed and not bool(st["dash_lb"]):
				st["dash_just"] = true
			st["dash_lb"] = pressed


func _apply_seat_button_release(seat: int, button_index: int) -> void:
	_apply_seat_button(seat, button_index, false)


func _apply_seat_motion(seat: int, axis: int, axis_value: float, edges := true) -> void:
	var st: Dictionary = _seat_states[seat]
	axis_value = axis_sample(axis, axis_value)
	match axis:
		JOY_AXIS_LEFT_X:
			st["left_x"] = axis_value
		JOY_AXIS_LEFT_Y:
			st["left_y"] = axis_value
		JOY_AXIS_RIGHT_X:
			st["right_x"] = axis_value
		JOY_AXIS_RIGHT_Y:
			st["right_y"] = axis_value
		JOY_AXIS_TRIGGER_LEFT:
			var was_lt := trigger_down(float(st["trigger_lt"]))
			st["trigger_lt"] = axis_value
			if edges and trigger_down(axis_value) and not was_lt:
				st["dash_just"] = true
		JOY_AXIS_TRIGGER_RIGHT:
			st["trigger_rt"] = axis_value
