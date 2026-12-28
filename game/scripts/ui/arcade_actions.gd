extends HBoxContainer

## Shared pause and results controls for the three single-screen arcade games.
const Menu := preload("res://scripts/ui/menu_style.gd")

var _resume: Button
var _retry: Button
var _leave: Button
var _toggle: Callable
var _keyboard: Callable
var _exit: Callable


func _init(
	y: int,
	toggle: Callable,
	retry: Callable,
	leave: Callable,
	keyboard: Callable,
	retry_text := "Retry",
	leave_text := "Arcade"
) -> void:
	position = Vector2(228, y)
	size = Vector2(504, 44)
	z_index = 101
	add_theme_constant_override("separation", 12)
	_toggle = toggle
	_keyboard = keyboard
	_exit = leave
	_resume = Menu.option(self, "ResumeBtn", "Resume", toggle)
	_retry = Menu.option(self, "RetryBtn", retry_text, retry)
	_leave = Menu.option(self, "ArcadeBtn", leave_text, leave)
	hide()


func update_choices(stopped: bool, finished: bool) -> void:
	visible = stopped and not SeatInput.reassign_mode
	if not visible:
		return
	_resume.visible = not finished
	var buttons := [_retry, _leave] if finished else [_resume, _retry, _leave]
	for i in buttons.size():
		var b: Button = buttons[i]
		b.focus_neighbor_left = buttons[i - 1].get_path()
		b.focus_neighbor_right = buttons[(i + 1) % buttons.size()].get_path()
		b.focus_neighbor_top = b.focus_neighbor_left
		b.focus_neighbor_bottom = b.focus_neighbor_right
	buttons.front().grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if SeatInput.reassign_mode:
		if not event.is_action_pressed("ui_accept"):
			return
		SeatInput.resolve_disconnect_continue_keyboard()
		_keyboard.call(-1, -1)
	elif (
		event is InputEventKey and event.is_action_pressed("pause_game")
		or (
			visible
			and event is InputEventJoypadButton
			and event.button_index == JOY_BUTTON_B
			and SeatInput.is_device_active_for_current_mode(event.device)
		)
	):
		if visible and not _resume.visible:
			_exit.call()
		else:
			_toggle.call()
	else:
		return
	get_viewport().set_input_as_handled()
