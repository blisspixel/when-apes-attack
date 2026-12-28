extends Control
## Temporary input monitor for Controls. Only the Save row commits a preview.

const Menu := preload("res://scripts/ui/menu_style.gd")
const INK := Color("#101329")
const CARD := Color("#171c38")
const GOLD := Color("#ffda39")
const CYAN := Color("#00f5ff")
const PAPER := Color("#fff7dc")
const MUTED := Color("#aab6d5")
const PROFILES := ["Small", "Standard", "Large"]
const BUTTONS := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START]
const MENU_BUTTONS := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A, JOY_BUTTON_B]

var _profile: int
var _modes: Array
var _peaks := [[], []]
var _buttons := [{}, {}]
var _jump_keys := [{}, {}]
var _hover := [false, false]
var _previous := [false, false]
var _pad_menu := false
var _zone_label: Label
var _hover_label: Label
var _status: Label


func _ready() -> void:
	custom_minimum_size = Vector2(740, 218)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for seat in 2:
		_reset_seat(seat)
	SeatInput.seat_assignment_changed.connect(_reset_seat)
	Input.joy_connection_changed.connect(_refresh_count)


func _exit_tree() -> void:
	SeatInput.seat_assignment_changed.disconnect(_reset_seat)
	Input.joy_connection_changed.disconnect(_refresh_count)


func add_options(box: VBoxContainer, leave: Callable) -> void:
	var zone := Menu.option(box, "PadDiagZoneBtn", "Stick dead zone", cycle_zone, 16)
	_zone_label = Menu.detail(zone, "")
	var mode := Menu.option(box, "PadDiagHoverBtn", "Hover mode", cycle_hover, 16)
	_hover_label = Menu.detail(mode, "")
	var undo := Menu.option(box, "PadDiagUndoBtn", "Undo preview", _undo, 16)
	var save := Menu.option(box, "PadDiagSaveBtn", "Save changes", _save, 16)
	_status = Menu.detail(save, "")
	var back := Menu.option(box, "PadDiagBackBtn", "Back", leave, 16)
	Menu.detail(back, "Discard unsaved changes")
	_undo()
	Menu.column([zone, mode, undo, save, back])


func _changed() -> bool:
	return _profile != GameData.stick_profile or _modes != GameData.controls.toggle


func _refresh() -> void:
	_zone_label.text = PROFILES[_profile]
	_hover_label.text = "P1 %s / P2 %s" % [_mode(0), _mode(1)]
	_status.text = "Preview only" if _changed() else "Current settings"
	queue_redraw()


func _mode(seat: int) -> String:
	return "Tap" if _modes[seat] else "Hold"


func _undo() -> void:
	_profile = GameData.stick_profile
	_modes = GameData.controls.toggle.duplicate()
	_refresh_hover()
	_refresh()


func _save() -> void:
	if not _changed():
		return
	if not GameData.save_pad_settings(_profile, _modes):
		_status.text = "Could not save. Preview still active."
		return
	_status.text = "Saved"


func cycle_zone() -> void:
	_profile = (_profile + 1) % PROFILES.size()
	_refresh()


func cycle_hover() -> void:
	_modes[0] = not _modes[0]
	if not _modes[0]:
		_modes[1] = not _modes[1]
	_refresh_hover()
	_refresh()


func _refresh_hover() -> void:
	for seat in 2:
		_hover[seat] = _previous[seat] and not _modes[seat]


func _refresh_count(_device: int, _connected: bool) -> void:
	queue_redraw()


func _reset_seat(seat: int, _device := -1) -> void:
	_peaks[seat] = [0.0, 0.0, 0.0, 0.0]
	_measure(seat)
	_buttons[seat].clear()
	_jump_keys[seat].clear()
	_hover[seat] = false
	_previous[seat] = false
	if seat == 0:
		_pad_menu = false
	queue_redraw()


func step_hover_preview(seat: int, down: bool) -> bool:
	if not _modes[seat]:
		_hover[seat] = down
	elif down and not _previous[seat]:
		_hover[seat] = not _hover[seat]
	_previous[seat] = down
	return _hover[seat]


func _jump(seat: int) -> void:
	var button: int = GameData.controls.buttons[2]
	step_hover_preview(seat, _buttons[seat].has(button) or not _jump_keys[seat].is_empty())
	queue_redraw()


func _measure(seat: int) -> void:
	var axes := SeatInput.seat_axes(seat)
	var peaks: Array = _peaks[seat]
	peaks[0] = maxf(peaks[0], absf(axes[0]))
	peaks[1] = maxf(peaks[1], Vector2(axes[2], axes[3]).length())
	peaks[2] = maxf(peaks[2], axes[4])
	peaks[3] = maxf(peaks[3], axes[5])
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		for seat in 2:
			var code: int = GameData.controls.keys[2 + seat * 7]
			if event.keycode == code or (seat == 0 and event.keycode == KEY_W):
				get_viewport().set_input_as_handled()
				if event.pressed:
					_jump_keys[seat][event.keycode] = true
				else:
					_jump_keys[seat].erase(event.keycode)
				_jump(seat)
				return
		# Space remains a test input after rebinding Jump. Enter selects rows.
		if event.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion or event is InputEventJoypadButton:
		var seat := SeatInput.get_device_seat(event.device)
		if seat == 0 and _pad_menu and event is InputEventJoypadButton:
			if event.button_index in MENU_BUTTONS:
				return
		get_viewport().set_input_as_handled()
		if seat < 0:
			return
		if event is InputEventJoypadMotion:
			SeatInput.track_menu_motion(event)
			_measure(seat)
		elif seat == 0 and event.button_index == JOY_BUTTON_BACK:
			if event.pressed:
				_pad_menu = not _pad_menu
				_buttons[0].clear()
				_jump(0)
		elif seat != 0 or not _pad_menu:
			if event.pressed:
				_buttons[seat][event.button_index] = true
			else:
				_buttons[seat].erase(event.button_index)
			_jump(seat)


func _seat_snapshot(seat: int) -> Dictionary:
	var a := SeatInput.seat_axes(seat)
	var right := Vector2(a[2], a[3])
	return {
		"assigned": SeatInput.is_seat_using_gamepad(seat),
		"left": Vector2(a[0], a[1]), "right": right,
		"move": SeatInput.filter_move(a[0], _profile),
		"aim": SeatInput.filter_aim(right, _profile),
		"lt": a[4], "rt": a[5],
		"dash": SeatInput.trigger_down(a[4]), "fire": SeatInput.trigger_down(a[5]),
		"peaks": _peaks[seat].duplicate(),
		"buttons": _buttons[seat].keys(),
		"hover_mode": _mode(seat), "hover": _hover[seat],
	}


func get_diagnostics_snapshot(connected_count := -1) -> Dictionary:
	if connected_count < 0:
		connected_count = Input.get_connected_joypads().size()
	var seats := [_seat_snapshot(0), _seat_snapshot(1)]
	var assigned := int(seats[0].assigned) + int(seats[1].assigned)
	return {
		"seats": seats, "menu": _pad_menu, "changed": _changed(),
		"unassigned": maxi(0, connected_count - assigned),
		"profile_index": _profile,
		"move_deadzone": SeatInput.MOVE_ZONES[_profile],
		"aim_deadzone": SeatInput.AIM_ZONES[_profile],
		"trigger_threshold": SeatInput.TRIGGER_THRESHOLD,
	}


func _text(pos: Vector2, copy: String, width: float, color := PAPER, px := 12) -> void:
	draw_string(ThemeDB.fallback_font, pos, copy, HORIZONTAL_ALIGNMENT_CENTER, width, px, color)


func _stick(pos: Vector2, raw: Vector2, output: float, peak: float, move: bool) -> void:
	var center := pos + Vector2(49, 43)
	var radius := 25.0
	draw_circle(center, radius, INK)
	draw_arc(center, radius, 0.0, TAU, 36, MUTED, 1.5)
	if move:
		var edge: float = radius * SeatInput.MOVE_ZONES[_profile]
		for side in [-1, 1]:
			var mid := center + Vector2(side * edge, 0)
			draw_line(mid - Vector2(0, 23), mid + Vector2(0, 23), GOLD, 1.5)
	else:
		draw_arc(center, radius * SeatInput.AIM_ZONES[_profile], 0.0, TAU, 28, GOLD, 1.5)
	var dot := center + raw.limit_length(1.0) * radius
	draw_line(center, dot, MUTED, 2.0)
	draw_circle(dot, 4.0, PAPER if output else MUTED)
	_text(pos + Vector2(0, 11), "Move X" if move else "Aim radius", 98)
	var value := raw.x if move else raw.length()
	_text(pos + Vector2(0, 85), "%.3f to %.3f" % [value, output], 98)
	_text(pos + Vector2(0, 103), "Peak %.3f" % peak, 98, MUTED)


func _trigger(pos: Vector2, tag: String, value: float, peak: float, down: bool) -> void:
	var status := "ON" if down else "off"
	_text(pos, "%s %s  %.3f  Peak %.2f" % [tag, status, value, peak], 148)
	var bar := pos + Vector2(5, 5)
	draw_rect(Rect2(bar, Vector2(138, 8)), INK)
	draw_rect(Rect2(bar, Vector2(138 * value, 8)), GOLD if down else MUTED)
	var tick := bar + Vector2(138 * SeatInput.TRIGGER_THRESHOLD, 0)
	draw_line(tick - Vector2(0, 2), tick + Vector2(0, 10), PAPER, 2.0)


func _card(pos: Vector2, seat: int, state: Dictionary, accent: Color) -> void:
	draw_rect(Rect2(pos, Vector2(360, 158)), CARD)
	var owner := "Controller" if state.assigned else "Keyboard"
	var keys := GameData.controls.key(2, seat)
	if seat == 0:
		keys += " / W"
	if state.assigned:
		keys += " / " + GameData.controls.pad(2)
	var title := "P%d   %s     Jump   %s" % [seat + 1, owner, keys]
	_text(pos + Vector2(0, 20), title, 360, accent, 14)
	_stick(pos + Vector2(3, 34), state.left, state.move, state.peaks[0], true)
	_stick(pos + Vector2(104, 34), state.right, state.aim.length(), state.peaks[1], false)
	_trigger(pos + Vector2(206, 45), "LT", state.lt, state.peaks[2], state.dash)
	_trigger(pos + Vector2(206, 77), "RT", state.rt, state.peaks[3], state.fire)
	for i in BUTTONS.size():
		var corner := pos + Vector2(211 + i * 28, 99)
		var down: bool = BUTTONS[i] in state.buttons
		draw_rect(Rect2(corner, Vector2(25, 21)), accent if down else INK)
		var tag: String = ["A", "B", "X", "Y", "ST"][i]
		_text(corner + Vector2(0, 15), tag, 25, INK if down else PAPER)
	var hover := "Hover %s    %s" % [state.hover_mode, "ON" if state.hover else "Idle"]
	_text(pos + Vector2(206, 141), hover, 148, accent if state.hover else MUTED, 13)


func _draw() -> void:
	var snap := get_diagnostics_snapshot()
	var header := "Raw to filtered     Move >= %.2f     Aim > %.2f     Triggers > %.2f"
	var values := [snap.move_deadzone, snap.aim_deadzone, snap.trigger_threshold]
	_text(Vector2(size.x / 2 - 367, 16), header % values, 532, PAPER, 13)
	var extra := "%d unassigned" % snap.unassigned
	if snap.unassigned:
		extra += " (ignored)"
	_text(Vector2(size.x / 2 + 165, 16), extra, 202, GOLD if snap.unassigned else MUTED, 13)
	_card(Vector2(size.x / 2 - 367, 26), 0, snap.seats[0], GOLD)
	_card(Vector2(size.x / 2 + 7, 26), 1, snap.seats[1], CYAN)
	var hint := "Try your jump keys. Connect a controller to test the sticks and triggers."
	if snap.seats[1].assigned:
		hint = "P2 can keep testing. Use the keyboard or mouse for the menu."
	if snap.seats[0].assigned:
		hint = "Test buttons freely. Press P1 View / Select to use the menu."
		if _pad_menu:
			hint = "P1 menu     D-pad to move     A to choose     B to exit     View / Select to test"
	_text(Vector2(0, 207), hint, size.x, GOLD, 14)
