extends Node2D

## A short downhill time trial on the return side of the orbital mail line.
## Integrate in metres and evaluate every gate crossed during the physics tick.

signal return_to_menu

enum State { READY, RACING, PAUSED, FINISHED }

const INK := Color("#101331")
const GOLD := Color("#ffdf51")
const ICE := Color("#5effee")
const RED := Color("#ff805e")
const MILK := Color("#fff9eb")
const HOP := 0.80
const LANES := [-0.65, 0.0, 0.65]
const TARGET := 42.0

var track_length := 1800.0
var gates: Array[Dictionary] = []
var state := State.READY
var clock := 0.0
var distance := 0.0
var speed := 0.0
var rider_x := 0.0
var lean := 0.0
var lift := 0.0
var boost := 0.0
var impact := 0.0
var rings := 0
var crashes := 0
var best_time := 0.0

var _hud := Node2D.new()
var _font := ThemeDB.fallback_font
var _jump := 0.0
var _buffer := 0.0
var _next := 0
var _selection := 0
var _resume := State.READY
var _was_coop: bool
var _notice := ""
var _notice_until := 0.0
var _chain := 0
var _ring_count := 0
var _splits: Array[float] = []


func _ready() -> void:
	_was_coop = GameData.coop_mode
	GameData.coop_mode = false
	SeatInput.register_gameplay_owner(self)
	SeatInput.seat_pause_pressed.connect(_pause)
	SeatInput.seat_controller_disconnected.connect(_disconnect)
	SeatInput.seat_controller_reassigned.connect(_reconnect)
	AudioEngine.play_music("jungle")
	_course()
	var view := Node2D.new()
	view.set_script(load("res://scripts/modes/reentry_view.gd"))
	add_child(view)
	_hud.draw.connect(_overlay)
	add_child(_hud)
	_set_state(State.READY)


func _exit_tree() -> void:
	SeatInput.unregister_gameplay_owner(self)
	GameData.coop_mode = _was_coop


func _course() -> void:
	# A safe first boost. Chase the ring line through progressively tighter
	# changes of lane. A double crate always leaves one grounded exit.
	for row in [
		[64, ".o."], [118, ".>."], [178, "o.."], [245, "oX."], [308, ">X."],
		[372, ".o."], [428, ".Xo"], [497, "..>"], [562, "XXo"],
		[635, ".o."], [694, "o.X"], [749, ">X."], [800, "Xo."], [854, ".>X"],
		[907, ".Xo"], [967, "X.o"], [1020, ".X>"], [1080, "XoX"], [1139, "o.."],
		[1210, ">XX"], [1262, ".o."], [1316, ".Xo"], [1364, "X.>"], [1417, "XX."],
		[1461, ".oX"], [1512, "oXX"], [1563, ">.."], [1610, "Xo."],
		[1668, ".Xo"], [1725, "..>"]
	]:
		for lane in 3:
			var glyph: String = row[1][lane]
			if glyph == ".":
				continue
			var kind: String = {"o": "ring", ">": "ramp", "X": "crate"}[glyph]
			gates.append({"z": float(row[0]), "x": LANES[lane], "kind": kind})
			_ring_count += int(kind == "ring")
	gates.append({"z": track_length, "x": 0.0, "kind": "finish"})


func _restart() -> void:
	clock = 0
	distance = 0
	speed = 0
	rider_x = 0
	lean = 0
	lift = 0
	boost = 0
	impact = 0
	rings = 0
	crashes = 0
	_next = 0
	_jump = 0
	_buffer = 0
	_chain = 0
	_notice_until = 0
	_splits.clear()
	_set_state(State.READY)


func _physics_process(delta: float) -> void:
	_hud.queue_redraw()
	if state in [State.PAUSED, State.FINISHED]:
		return
	var pad := SeatInput.consume_seat_controls(0)
	var jump := Input.is_action_just_pressed("jump") or bool(pad.jump_just)
	var turn := Input.get_axis("move_left", "move_right")
	if absf(pad.move_x) > absf(turn):
		turn = pad.move_x
	if state == State.READY:
		if jump or pad.fire_held or absf(turn) > 0.2:
			_set_state(State.RACING)
			speed = 14
		return
	var brake := Input.is_action_pressed("brake") or bool(pad.brake_held)
	clock += delta
	impact = maxf(0, impact - delta)
	boost = maxf(0, boost - delta)
	_buffer = 0.12 if jump else maxf(0, _buffer - delta)
	_jump = maxf(0, _jump - delta)
	if _jump <= 0 and _buffer > 0:
		_jump = HOP
		_buffer = 0
		AudioEngine.play_synth("banana", 0.65, 0.7, -14.0)
	lift = 4.0 * (_jump / HOP) * (1.0 - _jump / HOP)
	var cruise := 60.0 if boost > 0 else 40.0
	speed = move_toward(speed, 19.0 if brake else cruise, (58.0 if brake else 26.0) * delta)
	lean = move_toward(lean, turn, delta * (11 if turn else 15))
	rider_x = clampf(rider_x + lean * delta * (1.9 if lift else 2.3), -0.95, 0.95)
	distance = minf(track_length, distance + speed * delta)
	while _next < gates.size() and distance >= float(gates[_next].z):
		_cross(gates[_next])
		_next += 1
	if _splits.size() < 2 and distance >= 600 * (_splits.size() + 1):
		_splits.append(clock)
		_flash("SPLIT    %05.2f s" % clock)


func _cross(gate: Dictionary) -> void:
	var offset := absf(rider_x - float(gate.x))
	match gate.kind:
		"ring":
			if offset > 0.31:
				_chain = 0
				return
			rings += 1
			_chain += 1
			boost = maxf(boost, minf(1.4, 0.35 * _chain))
			var pitch := minf(1.55, 0.85 + _chain * 0.12)
			AudioEngine.play_synth("banana", pitch, pitch)
			_flash("RING CHAIN    x%d" % _chain)
		"ramp":
			if offset < 0.32 and lift < 0.2:
				boost = 2.0
				AudioEngine.play_synth("unlock", 1.25, 1.25)
				_flash("EXPRESS")
		"crate":
			if offset < 0.30 and lift < 0.36:
				crashes += 1
				speed = 10
				boost = 0
				_chain = 0
				impact = 0.45
				_flash("CARGO    /    HOP OR STEER")
				AudioEngine.play_synth("punch")
				Juice.rumble_all(0.25, 0.18, 0.15)
		"finish":
			if not best_time or clock < best_time:
				best_time = clock
			_set_state(State.FINISHED)
			AudioEngine.play_synth("unlock")


func _flash(message: String) -> void:
	_notice = message
	_notice_until = clock + 0.7


func _set_state(next: State) -> void:
	state = next
	_selection = 0
	SeatInput.pause_overlay_active = state in [State.PAUSED, State.FINISHED]
	SeatInput.clear_all_states()


func _pause(_seat := -1) -> void:
	if SeatInput.reassign_mode or state == State.FINISHED:
		return
	if state == State.PAUSED:
		_set_state(_resume)
	else:
		_resume = state
		_set_state(State.PAUSED)


func _disconnect(_seat: int, _device: int) -> void:
	if state != State.PAUSED:
		_resume = state
		_set_state(State.PAUSED)


func _reconnect(_seat: int, _device: int) -> void:
	if _resume == State.FINISHED:
		_set_state(State.FINISHED)


func _choices() -> Array:
	return ["RETRY", "MENU"] if state == State.FINISHED else ["RESUME", "RETRY", "MENU"]


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if SeatInput.reassign_mode:
		if event.is_action_pressed("ui_accept"):
			SeatInput.resolve_disconnect_continue_keyboard()
			_reconnect(-1, -1)
	elif event is InputEventKey and event.keycode in [KEY_ESCAPE, KEY_P]:
		if state == State.FINISHED:
			return_to_menu.emit()
		else:
			_pause()
	elif state not in [State.PAUSED, State.FINISHED]:
		return
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		_selection = posmod(_selection - 1, _choices().size())
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		_selection = posmod(_selection + 1, _choices().size())
	elif event.is_action_pressed("ui_accept"):
		match _choices()[_selection]:
			"RESUME": _pause()
			"RETRY": _restart()
			"MENU": return_to_menu.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _label(x: float, y: float, text: String, size: int, color := MILK) -> void:
	_hud.draw_string(_font, Vector2(x - 480, y), text, HORIZONTAL_ALIGNMENT_CENTER, 960, size, color)


func _overlay() -> void:
	_hud.draw_rect(Rect2(0, 0, 960, 60), INK)
	_hud.draw_rect(Rect2(0, 55, 960 * distance / track_length, 5), ICE)
	var sector := ["ORBIT", "SKYWAY", "JUNGLE"][mini(2, int(distance / 600))] as String
	_label(134, 34, "RE-ENTRY    /    " + sector, 18, ICE)
	_label(345, 35, "%04d m" % int(track_length - distance), 19)
	_label(500, 35, "%3d km/h" % roundi(speed * 3.6), 19, ICE if boost else MILK)
	_label(675, 35, "RINGS   %d/%d" % [rings, _ring_count], 18, GOLD)
	_label(861, 37, "%05.2f s" % clock, 26)
	_hud.draw_rect(Rect2(0, 498, 960, 42), INK)
	var help := "A / D   Steer          Space   Hop          S   Brake          Esc   Pause"
	if GameData.using_gamepad:
		help = "Left stick   Steer          A   Hop          B   Brake          Start   Pause"
	_label(480, 525, help, 16)
	if state == State.READY:
		_hud.draw_rect(Rect2(183, 105, 594, 135), INK)
		_label(480, 146, "LAST POST TO SIMIA-9", 28, GOLD)
		_label(480, 179, "Beat 42 s. Chain gold rings and ride the blue arrows.", 18)
		var start := "A" if GameData.using_gamepad else "Space"
		_label(480, 216, "%s   /   Drop from orbit" % start, 20, ICE)
	elif state == State.RACING and clock < _notice_until:
		_hud.draw_rect(Rect2(328, 74, 304, 33), INK)
		_label(480, 98, _notice, 17, RED if impact else GOLD)
	elif state in [State.PAUSED, State.FINISHED]:
		_result()


func _result() -> void:
	_hud.draw_rect(Rect2(179, 130, 602, 250), INK)
	_hud.draw_rect(Rect2(179, 130, 602, 250), GOLD, false, 3)
	if SeatInput.reassign_mode:
		_label(480, 220, "CONTROLLER DISCONNECTED", 25, GOLD)
		_label(480, 283, "Press A on a pad or Enter for keyboard.", 18)
		return
	var title := "TIME OUT"
	if state == State.FINISHED:
		title = "EXPRESS MAIL" if clock < TARGET else "DELIVERED"
	_label(480, 180, title, 29, GOLD)
	var best := "Best   %05.2f s" % best_time if best_time else "Target   42 s"
	_label(480, 218, "%05.2f s      /      %s" % [clock, best], 22)
	_label(480, 250, "%d rings      /      %d bumps" % [rings, crashes], 17, ICE)
	var choices := _choices()
	for i in choices.size():
		var x := 480.0 + (i - (choices.size() - 1) / 2.0) * 171.0
		var active := i == _selection
		_hud.draw_rect(Rect2(x - 76, 278, 152, 44), GOLD if active else MILK)
		_label(x, 307, choices[i], 18, INK)
	_label(480, 352, "Left / Right     Select with A or Enter", 15)
