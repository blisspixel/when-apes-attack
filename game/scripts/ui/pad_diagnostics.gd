extends Control

## Live per-seat controller & deadzone diagnostics monitor inside Controls (Issue #23).
## Visualizes active P1/P2 seat ownership, stick deadzone radii (MOVE_ZONES / AIM_ZONES),
## trigger thresholds, and any unassigned controllers without mutating seat assignments.

const INK := Color("#101329")
const CARD := Color("#171c38")
const GOLD := Color("#ffda39")
const CYAN := Color("#00f5ff")
const PAPER := Color("#fff7dc")
const MUTED := Color("#8894b8")
const WARN := Color("#ff6b35")

var _hover_preview: Array[bool] = [false, false]
var _prev_jump: Array[bool] = [false, false]


func _ready() -> void:
	custom_minimum_size = Vector2(740, 206)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _is_seat_jump_pressed(seat: int, dev: int) -> bool:
	if dev >= 0:
		var raw_btn: int = int(GameData.controls.buttons[2]) if GameData.controls.buttons.size() > 2 else JOY_BUTTON_A
		if Input.is_joy_button_pressed(dev, raw_btn):
			return true
	if seat == 0:
		var k: int = int(GameData.controls.keys[2]) if GameData.controls.keys.size() > 2 else KEY_SPACE
		return Input.is_key_pressed(k) or Input.is_key_pressed(KEY_W)
	var k2: int = int(GameData.controls.keys[9]) if GameData.controls.keys.size() > 9 else KEY_I
	return Input.is_key_pressed(k2)


func step_hover_preview(seat: int, jump_pressed: bool) -> bool:
	var idx := clampi(seat, 0, 1)
	var just := jump_pressed and not _prev_jump[idx]
	_prev_jump[idx] = jump_pressed
	var is_tap := bool(GameData.controls.toggle[idx])
	if is_tap:
		if just:
			_hover_preview[idx] = not _hover_preview[idx]
	else:
		_hover_preview[idx] = jump_pressed
	return _hover_preview[idx]


func _process(_delta: float) -> void:
	step_hover_preview(0, _is_seat_jump_pressed(0, SeatInput.get_seat_device(0)))
	step_hover_preview(1, _is_seat_jump_pressed(1, SeatInput.get_seat_device(1)))
	queue_redraw()


func get_diagnostics_snapshot(connected_override: Array = []) -> Dictionary:
	var connected: Array = connected_override if not connected_override.is_empty() else Input.get_connected_joypads()
	var p1 := SeatInput.get_seat_device(0)
	var p2 := SeatInput.get_seat_device(1)
	var unassigned: Array[int] = []
	for dev in connected:
		var did := int(dev)
		if did != p1 and did != p2:
			unassigned.append(did)
	var prof := clampi(GameData.stick_profile, 0, SeatInput.MOVE_ZONES.size() - 1)
	return {
		"p1_device": p1,
		"p2_device": p2,
		"connected_count": connected.size(),
		"unassigned_devices": unassigned,
		"profile_index": prof,
		"move_deadzone": float(SeatInput.MOVE_ZONES[prof]),
		"aim_deadzone": float(SeatInput.AIM_ZONES[prof]),
		"trigger_threshold": SeatInput.TRIGGER_THRESHOLD,
		"p1_left_x": Input.get_joy_axis(p1, JOY_AXIS_LEFT_X) if p1 >= 0 else 0.0,
		"p2_left_x": Input.get_joy_axis(p2, JOY_AXIS_LEFT_X) if p2 >= 0 else 0.0,
		"p1_hover_mode": "TAP" if bool(GameData.controls.toggle[0]) else "HOLD",
		"p2_hover_mode": "TAP" if bool(GameData.controls.toggle[1]) else "HOLD",
		"p1_hover_active": _hover_preview[0],
		"p2_hover_active": _hover_preview[1],
	}


func _draw_stick(center: Vector2, rad: float, raw: Vector2, deadzone: float, tag: String, accent: Color) -> void:
	draw_circle(center, rad, INK)
	draw_arc(center, rad, 0.0, TAU, 24, MUTED, 2.0)
	draw_circle(center, rad * deadzone, Color(GOLD.r, GOLD.g, GOLD.b, 0.16))
	draw_arc(center, rad * deadzone, 0.0, TAU, 18, GOLD, 1.5)
	var clamped := raw.limit_length(1.0)
	var dot := center + clamped * rad
	draw_line(center, dot, accent, 2.0)
	draw_circle(dot, 4.5, PAPER if raw.length() >= deadzone else MUTED)
	draw_string(ThemeDB.fallback_font, center + Vector2(-28, rad + 14), tag, HORIZONTAL_ALIGNMENT_CENTER, 56, 11, MUTED)


func _draw_seat_card(origin: Vector2, width: float, seat: int, dev: int, move_dz: float, aim_dz: float, accent: Color) -> void:
	var fnt := ThemeDB.fallback_font
	var rect := Rect2(origin, Vector2(width, 140))
	draw_rect(rect, CARD)
	draw_rect(rect, accent if dev >= 0 else MUTED, false, 2.0)
	var owner_txt := "PAD #%d" % dev if dev >= 0 else "KEYBOARD / UNASSIGNED"
	draw_string(fnt, origin + Vector2(12, 20), "P%d SEAT: %s" % [seat + 1, owner_txt], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, accent if dev >= 0 else MUTED)
	var left_v := Vector2(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X), Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)) if dev >= 0 else Vector2.ZERO
	var right_v := Vector2(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X), Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y)) if dev >= 0 else Vector2.ZERO
	_draw_stick(origin + Vector2(56, 72), 32.0, left_v, move_dz, "MOVE ST", accent)
	_draw_stick(origin + Vector2(150, 72), 32.0, right_v, aim_dz, "AIM ST", accent)
	var lt := clampf(Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT), 0.0, 1.0) if dev >= 0 else 0.0
	var rt := clampf(Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT), 0.0, 1.0) if dev >= 0 else 0.0
	for pair in [["LT", lt, 38.0], ["RT", rt, 62.0]]:
		var bx := origin.x + 214.0
		var by := origin.y + float(pair[2])
		draw_string(fnt, Vector2(bx, by + 11), str(pair[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER)
		draw_rect(Rect2(bx + 24, by, 102, 12), INK)
		draw_rect(Rect2(bx + 24, by, 102.0 * float(pair[1]), 12), accent if float(pair[1]) >= SeatInput.TRIGGER_THRESHOLD else MUTED)
		var tx := bx + 24.0 + 102.0 * SeatInput.TRIGGER_THRESHOLD
		draw_line(Vector2(tx, by - 2), Vector2(tx, by + 14), GOLD, 2.0)
	var btns := [[JOY_BUTTON_A, "A"], [JOY_BUTTON_B, "B"], [JOY_BUTTON_X, "X"], [JOY_BUTTON_Y, "Y"], [JOY_BUTTON_START, "ST"]]
	for i in btns.size():
		var px := origin.x + 214.0 + float(i) * 26.0
		var py := origin.y + 88.0
		var down := dev >= 0 and Input.is_joy_button_pressed(dev, btns[i][0])
		draw_rect(Rect2(px, py, 22, 22), accent if down else INK)
		draw_rect(Rect2(px, py, 22, 22), accent if down else MUTED, false, 1.5)
		draw_string(fnt, Vector2(px, py + 15), str(btns[i][1]), HORIZONTAL_ALIGNMENT_CENTER, 22, 11, INK if down else PAPER)
	var hover_mode := "TAP" if bool(GameData.controls.toggle[seat]) else "HOLD"
	var hover_on := _hover_preview[seat]
	var pill := Rect2(origin + Vector2(214, 116), Vector2(126, 17))
	draw_rect(pill, accent if hover_on else INK)
	draw_rect(pill, accent if hover_on else MUTED, false, 1.5)
	draw_string(
		fnt,
		pill.position + Vector2(0, 12),
		"HOVER %s: %s" % [hover_mode, "ON" if hover_on else "IDLE"],
		HORIZONTAL_ALIGNMENT_CENTER,
		pill.size.x,
		10,
		INK if hover_on else PAPER,
	)


func _draw() -> void:
	var fnt := ThemeDB.fallback_font
	var snap := get_diagnostics_snapshot()
	var names := ["Small", "Standard", "Large"]
	var top_txt := "DEADZONE PROFILE: %s (MOVE %.2f · AIM %.2f · TRIG %.2f)   ·   CONNECTED: %d" % [
		names[int(snap["profile_index"])],
		float(snap["move_deadzone"]),
		float(snap["aim_deadzone"]),
		float(snap["trigger_threshold"]),
		int(snap["connected_count"]),
	]
	draw_string(fnt, Vector2(10, 18), top_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	_draw_seat_card(Vector2(8, 28), 356, 0, int(snap["p1_device"]), float(snap["move_deadzone"]), float(snap["aim_deadzone"]), GOLD)
	_draw_seat_card(Vector2(376, 28), 356, 1, int(snap["p2_device"]), float(snap["move_deadzone"]), float(snap["aim_deadzone"]), CYAN)
	var extra: Array = snap["unassigned_devices"]
	var foot := (
		"UNASSIGNED PAD(S): %s (ignored during seat-isolated gameplay & pause menus)" % [", ".join(extra.map(func(d): return "#" + str(d)))]
		if not extra.is_empty()
		else "ALL CONNECTED PADS ASSIGNED OR ON KEYBOARD — TEST STICKS, TRIGGERS, OR JUMP HOVER"
	)
	draw_string(fnt, Vector2(10, 190), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, WARN if not extra.is_empty() else MUTED)
