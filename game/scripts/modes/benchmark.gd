extends "res://scripts/modes/reentry.gd"

## Run the same course at the normal physics rate. Only completed render
## intervals count towards the report, never physics ticks or engine delta.
const Menu := preload("res://scripts/ui/menu_style.gd")
const WARMUP := 2.0

var warming_up := true
var report := {}
var _frames := PackedInt64Array()
var _previous_us := 0
var _elapsed_us := 0
var _vsync: int
var _results := VBoxContainer.new()
var _cancel := Menu.button("Back", 16, true)


func _ready() -> void:
	_build_track()
	_results.position = Vector2(180, 86)
	_results.size = Vector2(600, 368)
	_results.alignment = BoxContainer.ALIGNMENT_CENTER
	_results.add_theme_constant_override("separation", 8)
	add_child(_results)
	_cancel.position = Vector2(842, 500)
	_cancel.size = Vector2(106, 36)
	_cancel.pressed.connect(return_to_menu.emit)
	add_child(_cancel)
	RenderingServer.frame_post_draw.connect(_frame_drawn)
	tree_exiting.connect(_restore_display)
	_run()


func _run() -> void:
	_results.hide()
	for child in _results.get_children():
		child.queue_free()
	_cancel.show()
	_vsync = DisplayServer.window_get_vsync_mode()
	if _vsync != DisplayServer.VSYNC_DISABLED:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	warming_up = true
	report.clear()
	_frames.clear()
	_previous_us = 0
	_elapsed_us = 0
	_start_drive()


func _restore_display() -> void:
	if RenderingServer.frame_post_draw.is_connected(_frame_drawn):
		RenderingServer.frame_post_draw.disconnect(_frame_drawn)
	if DisplayServer.window_get_vsync_mode() != _vsync:
		DisplayServer.window_set_vsync_mode(_vsync)


func _start_drive() -> void:
	_restart()
	speed = 14
	state = State.RACING


# The demo has no player seats, disconnection prompts or pause menu.
func _set_state(next: State) -> void:
	state = next


func _unhandled_input(event: InputEvent) -> void:
	if (
		event.is_action_pressed("ui_cancel")
		or (
			event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
		)
	):
		get_viewport().set_input_as_handled()
		return_to_menu.emit()


func _physics_process(delta: float) -> void:
	if state == State.FINISHED:
		return
	if warming_up and clock >= WARMUP:
		warming_up = false
		_start_drive()
	# Chase the nearest ring or boost. Hop if a crate is still in our lane.
	var turn := 0.0
	var jump := false
	for i in range(_next, gates.size()):
		var gate := gates[i]
		var offset: float = gate.x - rider_x
		if gate.kind in ["ring", "ramp"]:
			turn = signf(offset) if absf(offset) > 0.035 else 0.0
			break
		if gate.kind == "crate" and absf(offset) < 0.30 and gate.z - distance <= speed * 0.32:
			jump = lift == 0
	_advance(delta, turn, jump, false)
	_hud.queue_redraw()
	if state == State.FINISHED:
		_finish_run()


func _frame_drawn() -> void:
	if warming_up or state != State.RACING:
		return
	var now := Time.get_ticks_usec()
	if _previous_us > 0 and now > _previous_us:
		_frames.append(now - _previous_us)
		_elapsed_us += now - _previous_us
	_previous_us = now


static func summarize(intervals: PackedInt64Array) -> Dictionary:
	if intervals.is_empty():
		return {}
	var ordered := intervals.duplicate()
	ordered.sort()
	var total := 0
	var late := 0
	for us in ordered:
		total += us
		if us * 60 > 1000000:
			late += 1
	var n := ordered.size()
	return {
		"fps": n * 1000000.0 / total,
		"p99_ms": ordered[ceili(n * 0.99) - 1] / 1000.0,
		"late": late,
		"frames": n,
		"seconds": total / 1000000.0,
	}


static func classify_60hz(rep: Dictionary, is_web: bool = false) -> Dictionary:
	if rep.is_empty():
		return {"passed": false, "label": "NO FRAMES RECORDED"}
	var passed := (
		float(rep.get("fps", 0.0)) >= 58.0
		and float(rep.get("p99_ms", 999.0)) <= 18.0
		and int(rep.get("late", 1)) == 0
	)
	if passed:
		return {"passed": true, "label": "60 Hz TARGET MET"}
	if is_web:
		return {"passed": false, "label": "BELOW 60 Hz — BEST ON DESKTOP"}
	return {"passed": false, "label": "BELOW 60 Hz — FRAME DROPS DETECTED"}


func _finish_run() -> void:
	var sync := (
		"VSync off"
		if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED
		else "VSync on"
	)
	_restore_display()
	_cancel.hide()
	report = summarize(_frames)
	var size := get_window().size
	var verdict := classify_60hz(report, OS.has_feature("web"))
	if not report.is_empty():
		var stored := report.duplicate(true)
		stored["passed_60hz"] = bool(verdict["passed"])
		stored["verdict"] = str(verdict["label"])
		stored["vsync"] = sync
		stored["window"] = "%dx%d" % [size.x, size.y]
		GameData.last_benchmark = stored
	_results.show()
	Menu.label(_results, "CANOPY RALLY   /   BENCHMARK", 17, GOLD)
	if report.is_empty():
		Menu.label(_results, "No rendered frames recorded", 24)
	else:
		var headline := Menu.label(_results, "%.1f FPS" % report.fps, 42)
		headline.add_theme_font_override("font", Menu.lettering())
		Menu.label(
			_results,
			str(verdict["label"]),
			16,
			Color(0.25, 1.0, 0.45) if bool(verdict["passed"]) else Color(1.0, 0.65, 0.25),
		)
		Menu.label(
			_results,
			(
				"%.2f ms at the 99th percentile     /     Frames over 16.67 ms   %d"
				% [report.p99_ms, report.late]
			),
			17
		)
		Menu.label(
			_results,
			(
				"%d frames in %.2f s     /     %d x %d     /     %s"
				% [report.frames, report.seconds, size.x, size.y, sync]
			),
			16,
			Menu.NOTE
		)
	Menu.label(_results, "Frodo caught %d rings and hit %d crates." % [rings, crashes], 17, GOLD)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_results.add_child(row)
	var retry := Menu.option(row, "RetryBtn", "Run again", _run)
	Menu.option(row, "ReturnBtn", "Arcade", return_to_menu.emit)
	retry.grab_focus()


func _overlay() -> void:
	if state == State.FINISHED:
		_hud.draw_rect(Rect2(157, 82, 646, 376), INK)
		return
	_hud.draw_rect(Rect2(0, 0, 960, 58), INK)
	_label(150, 36, "CANOPY RALLY   /   BENCHMARK", 17, GOLD)
	_label(477, 36, "%04d m     /     1,800 m" % int(distance), 19)
	var status := "Warming up"
	if _elapsed_us:
		status = "%.1f FPS avg" % (_frames.size() * 1000000.0 / _elapsed_us)
	_label(810, 38, status, 23, GOLD)
	_hud.draw_rect(Rect2(0, 54, 960 * distance / track_length, 4), GOLD)
	_hud.draw_rect(Rect2(0, 496, 960, 44), INK)
	_label(
		407, 524, "Frodo is driving.     /     %d rings     /     %d bumps" % [rings, crashes], 17
	)
