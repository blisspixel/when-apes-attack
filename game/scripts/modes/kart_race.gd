extends Node2D

signal return_to_menu
signal delivered(reward: int)

enum State { READY, COUNTDOWN, RACING, PAUSED, FINISHED }

const Menu := preload("res://scripts/ui/menu_style.gd")
const Actions := preload("res://scripts/ui/arcade_actions.gd")
const Art := preload("res://scripts/modes/kart_art.gd")
const Course := preload("res://scripts/modes/rally_course.gd")
const Driver := preload("res://scripts/modes/rally_driver.gd")
const View := preload("res://scripts/modes/reentry_view.gd")
const START_BOOST_WINDOW := 0.35
const QUICK_START_WINDOW := 0.45

var drivers: Array = [0]
var campaign := false
var route := 0
var course: Course
var racers: Array[Driver] = []
var state := State.READY
var clock := 0.0
var reward := 0

var _resume := State.READY
var _actions: Actions
var _hud := Node2D.new()
var _font := Menu.lettering()
var _was_coop: bool
var _jump_down := false
var _item_down := false
var _launch_ready: Array[bool] = [false, false]


func _ready() -> void:
	_was_coop = GameData.coop_mode
	GameData.coop_mode = drivers.size() == 2
	SeatInput.register_gameplay_owner(self)
	SeatInput.seat_pause_pressed.connect(_pause)
	SeatInput.seat_controller_disconnected.connect(_disconnect)
	SeatInput.seat_controller_reassigned.connect(_reconnect)
	course = Course.new(route)
	AudioEngine.play_music("factory" if route == 2 else "jungle")
	for seat in drivers.size():
		var window := Control.new()
		window.clip_contents = true
		window.size = Vector2(960, 540.0 / drivers.size())
		window.position.y = seat * window.size.y
		add_child(window)
		var view := View.new()
		view.field = self
		view.seat = seat
		window.add_child(view)
	_hud.draw.connect(_overlay)
	add_child(_hud)
	_actions = Actions.new(386, _pause, _restart, _leave, _reconnect, "Rematch")
	add_child(_actions)
	_restart()


func _exit_tree() -> void:
	if SeatInput.seat_pause_pressed.is_connected(_pause):
		SeatInput.seat_pause_pressed.disconnect(_pause)
	if SeatInput.seat_controller_disconnected.is_connected(_disconnect):
		SeatInput.seat_controller_disconnected.disconnect(_disconnect)
	if SeatInput.seat_controller_reassigned.is_connected(_reconnect):
		SeatInput.seat_controller_reassigned.disconnect(_reconnect)
	SeatInput.unregister_gameplay_owner(self)
	if not campaign:
		GameData.coop_mode = _was_coop


func _restart() -> void:
	clock = 0
	reward = 0
	_jump_down = false
	_item_down = false
	_launch_ready = [false, false]
	racers.clear()
	var order := drivers.duplicate()
	for id in Art.NAMES.size():
		if id not in drivers:
			order.append(id)
	for id in order:
		racers.append(Driver.new(id, racers.size(), drivers.size()))
	_set_state(State.READY)


func _leave() -> void:
	if campaign and state == State.FINISHED:
		delivered.emit(reward)
	else:
		return_to_menu.emit()


func _set_state(next: State) -> void:
	state = next
	_jump_down = false
	_item_down = false
	SeatInput.pause_overlay_active = state in [State.PAUSED, State.FINISHED]
	SeatInput.clear_all_states()
	_actions.update_choices(SeatInput.pause_overlay_active, state == State.FINISHED)
	if campaign:
		var button := _actions.get_node("ArcadeBtn") as Button
		button.text = "Act 3" if state == State.FINISHED else "Title"
		if state == State.FINISHED:
			button.grab_focus()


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
	_set_state(State.FINISHED if _resume == State.FINISHED else State.PAUSED)


func _controls(seat: int) -> Dictionary:
	var pad := SeatInput.consume_seat_controls(seat)
	if seat == 0:
		var turn := Input.get_axis("move_left", "move_right")
		if absf(turn) > absf(pad.move_x):
			pad.move_x = turn
		pad.jump_just = pad.jump_just or Input.is_action_just_pressed("jump")
		pad.dash_just = pad.dash_just or Input.is_action_just_pressed("dash")
		pad.brake_held = pad.brake_held or Input.is_action_pressed("brake")
	else:
		var turn := (
			int(Input.is_key_pressed(GameData.controls.keys[8]))
			- int(Input.is_key_pressed(GameData.controls.keys[7]))
		)
		if turn != 0:
			pad.move_x = turn
		var jump := Input.is_key_pressed(GameData.controls.keys[9])
		var item := Input.is_key_pressed(GameData.controls.keys[10])
		pad.jump_just = pad.jump_just or (jump and not _jump_down)
		pad.dash_just = pad.dash_just or (item and not _item_down)
		pad.brake_held = pad.brake_held or Input.is_key_pressed(GameData.controls.keys[11])
		_jump_down = jump
		_item_down = item
	return pad


func _physics_process(delta: float) -> void:
	_hud.queue_redraw()
	if state == State.PAUSED:
		return
	if state == State.FINISHED:
		# Settle the CPU times at four times playback speed. Never make the
		# humans wait to rematch or leave, and keep the same integration step.
		for tick in 4:
			for racer in racers:
				if racer.finish_time == 0:
					racer.autopilot(delta, course, racers)
		return
	var inputs := []
	for i in drivers.size():
		inputs.append(_controls(i))
		if state == State.READY and inputs[i].jump_just:
			clock = -3
			_set_state(State.COUNTDOWN)
	if state == State.READY:
		return
	if state == State.COUNTDOWN:
		for i in drivers.size():
			var win := QUICK_START_WINDOW if racers[i].id % 3 == 0 else START_BOOST_WINDOW
			if inputs[i].jump_just and not _launch_ready[i] and clock >= -win:
				_launch_ready[i] = true
				racers[i].notice = "Boost locked!"
				racers[i].notice_time = 0.6
				AudioEngine.play_synth("banana", 1.25, 1.35, -6.0)
		if ceili(-clock) != ceili(-clock - delta):
			AudioEngine.play_synth("banana")
		clock += delta
		if clock >= 0:
			clock = 0
			_set_state(State.RACING)
			for i in drivers.size():
				if _launch_ready[i]:
					racers[i].apply_perfect_start()
					_launch_ready[i] = false
			AudioEngine.play_synth("unlock")
		return
	clock += delta
	var finished := true
	for racer in racers:
		if racer.seat < 0:
			racer.autopilot(delta, course, racers)
		else:
			var pad: Dictionary = inputs[racer.seat]
			racer.drive(
				delta, course, racers, pad.move_x, pad.jump_just, pad.brake_held, pad.dash_just
			)
			if racer.finish_time == 0:
				finished = false
	if finished:
		if campaign:
			for i in drivers.size():
				reward = maxi(reward, [30, 20, 10, 0, 0, 0][place(racers[i]) - 1])
		_set_state(State.FINISHED)


func place(racer: Driver) -> int:
	var rank := 1
	for other in racers:
		if other.distance != racer.distance:
			rank += int(other.distance > racer.distance)
		elif other.finish_time != racer.finish_time:
			rank += int(other.finish_time < racer.finish_time)
		else:
			rank += int(other.id < racer.id)
	return rank


func _line(copy: String, y: float, px: int, color := Menu.PAPER, x := 0, width := 960) -> void:
	_hud.draw_string(_font, Vector2(x, y), copy, HORIZONTAL_ALIGNMENT_CENTER, width, px, color)


func _overlay() -> void:
	var dark := Color(Menu.INK, 0.92)
	if state in [State.RACING, State.COUNTDOWN]:
		for i in drivers.size():
			var racer := racers[i]
			var y := i * 270
			_hud.draw_rect(Rect2(0, y, 960, 36), dark)
			_line("P%d   %s" % [i + 1, Art.NAMES[racer.id]], y + 25, 17, Menu.PAPER, 0, 164)
			_line("%d / 6" % place(racer), y + 26, 21, Menu.GOLD, 161, 81)
			var district: String = ["Forest", "Market", "Neo-Simian"][course.district(
				racer.distance
			)]
			_line(
				"%s     %d m" % [district, ceili(Course.LENGTH - racer.distance)],
				y + 24,
				16,
				Menu.PAPER,
				245,
				233
			)
			_line("%d km/h" % (racer.speed * 3.6), y + 24, 16, Menu.PAPER, 475, 110)
			var map := GameData.controls
			var action := map.pad(3) if SeatInput.is_seat_using_gamepad(i) else map.key(3, i)
			var item := (
				"Collect a parcel"
				if not racer.item
				else "%s   %s" % [action, Driver.ITEMS[racer.item]]
			)
			_line(item, y + 24, 16, Menu.GOLD, 585, 192)
			var feedback := ""
			if racer.finish_time:
				feedback = "%.2f s" % racer.finish_time
			elif racer.incoming:
				feedback = "Coconut!"
			elif racer.drift >= 1:
				feedback = "Release drift!"
			elif racer.notice_time > 0:
				feedback = racer.notice
			elif racer.draft > 0.25:
				feedback = "Drafting..."
			elif racer.shield:
				feedback = "Insured  %.1f" % racer.shield
			else:
				feedback = "%.2f s" % clock if state == State.RACING else "Ready"
			_line(feedback, y + 24, 16, Menu.PAPER, 773, 186)
			_hud.draw_rect(
				Rect2(0, y + 34, 960 * racer.distance / Course.LENGTH, 3), Art.COLORS[racer.id]
			)
			for rival in racers:
				var marker := Vector2(5 + 950 * rival.distance / Course.LENGTH, y + 36)
				var radius := 5 if rival == racer else 3
				_hud.draw_circle(marker, radius + 1, Menu.INK)
				_hud.draw_circle(marker, radius, Art.COLORS[rival.id])
			if state == State.COUNTDOWN or clock < 0.7:
				var count := str(ceili(-clock)) if state == State.COUNTDOWN else "GO!"
				_hud.draw_circle(Vector2(480, y + 96), 38, Menu.INK)
				if state == State.COUNTDOWN and clock >= -QUICK_START_WINDOW:
					_hud.draw_arc(Vector2(480, y + 96), 44, 0, TAU, 28, Menu.GOLD, 3.0)
					_line("BOOST LOCKED!" if _launch_ready[i] else "HOP NOW FOR BOOST!", y + 150, 14, Menu.GOLD)
				_line(count, y + 111, 38, Menu.GOLD)
		return
	_hud.draw_rect(Rect2(103, 88, 754, 362), dark)
	if SeatInput.reassign_mode:
		_line("Controller disconnected", 206, 30, Menu.GOLD)
		_line("Reconnect or press Enter to use the keyboard.", 273, 20)
	elif state == State.FINISHED:
		_line("Freight delivered!" if campaign else "Finish order", 138, 32, Menu.GOLD)
		var order := racers.duplicate()
		order.sort_custom(func(a, b): return place(a) < place(b))
		for i in order.size():
			var racer: Driver = order[i]
			var label := "CPU" if racer.seat < 0 else "P%d" % (racer.seat + 1)
			var time := (
				"%.2f s" % racer.finish_time
				if racer.finish_time
				else "%d m left" % ceili(Course.LENGTH - racer.distance)
			)
			var color := Menu.PAPER if racer.seat < 0 else Menu.GOLD
			_line("%d   %s" % [i + 1, label], 172 + i * 30, 18, color, 220, 112)
			_line(Art.NAMES[racer.id], 172 + i * 30, 19, color, 340, 225)
			_line(time, 172 + i * 30, 18, color, 571, 168)
		_line(
			(
				"Act 3   /   Neo-Simian City     +%d bananas" % reward
				if campaign
				else Course.TITLES[route]
			),
			363,
			18
		)
	else:
		_line("PAUSED" if state == State.PAUSED else "CANOPY RALLY", 139, 30, Menu.GOLD)
		_line(Course.TITLES[route], 178, 24)
		_line(
			(
				"Beat the King's crew to the city. A podium earns bananas."
				if campaign
				else Course.TIPS[route]
			),
			211,
			17
		)
		var scheme := GameData.controls
		for i in drivers.size():
			var text := (
				"P%d     %s / %s  steer       %s  hop       %s  drift       %s  item"
				% [
					i + 1,
					scheme.key(0, i),
					scheme.key(1, i),
					scheme.key(2, i),
					scheme.key(4, i),
					scheme.key(3, i)
				]
			)
			_line(text, 258 + i * 29, 17)
		var pad_line := (
			"Pad     Stick  steer       %s  hop       %s  drift       %s  item"
			% [scheme.pad(2), scheme.pad(4), scheme.pad(3)]
		)
		_line(pad_line, 316, 17)
		_line("Hold drift through a bend, then release for a boost.", 357, 17, Menu.GOLD)
		if state == State.READY:
			_line("Press jump to start", 411, 23)
