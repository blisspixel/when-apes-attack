extends RefCounted

const Menu := preload("res://scripts/ui/menu_style.gd")
var _main: Node
var _note: Label
var _group := 0
var _waiting := -1
var _buttons: Array[Button] = []


func open(main: Node, group: int) -> void:
	_main = main
	_group = group
	_waiting = -1
	var controls = GameData.controls
	var box: VBoxContainer = main._page(
		["Player 1 keys", "Player 2 keys", "Controller buttons"][group], 660
	)
	main._back_action = main._open_controls.bind(group)
	box.add_theme_constant_override("separation", 4)
	var choices := []
	_buttons.clear()
	for i in [7, 6, 9][group]:
		var name_text: String = controls.TASKS[i]
		if i == 5 and group == 0:
			name_text = "Fire right / serve"
		var b := Menu.option(box, "Action%d" % i, name_text, _capture.bind(i), 16)
		Menu.detail(b, "")
		_buttons.append(b)
		choices.append(b)
	if group != 2:
		var hover := Menu.option(box, "HoverMode", "Hover mode", _toggle, 16)
		Menu.detail(hover, "")
		choices.append(hover)
	_note = Menu.label(box, "", 15, Menu.GOLD)
	choices.append(
		Menu.option(
			box,
			"Defaults",
			"Restore standard buttons" if group == 2 else "Restore both keyboards",
			_reset,
			16
		)
	)
	choices.append(Menu.option(box, "BackBtn", "Back", main._close_sub_panel, 16))
	_refresh()
	Menu.column(choices)


func _refresh() -> void:
	var controls = GameData.controls
	for i in _buttons.size():
		var text: String = controls.pad(i) if _group == 2 else controls.key(i, _group)
		if _group == 0 and i == 2:
			text += " or W"
		if _group == 0 and i == 6:
			text += " or Esc"
		_buttons[i].get_node("Detail").text = text
	if _group != 2:
		var hover = _buttons[0].get_parent().get_node("HoverMode/Detail")
		hover.text = "Tap on / tap off" if controls.toggle[_group] else "Hold"
	_note.text = "Choose a control to change it. Assigning a used input swaps the two."


func _toggle() -> void:
	var controls = GameData.controls
	controls.toggle[_group] = not controls.toggle[_group]
	GameData.save_settings()
	_refresh()


func _reset() -> void:
	var controls = GameData.controls
	if _group == 2:
		controls.buttons = controls.BUTTONS.duplicate()
	else:
		controls.keys = controls.KEYS.duplicate()
		controls.toggle.fill(false)
	controls.apply()
	GameData.save_settings()
	_refresh()


func _capture(index: int) -> void:
	_waiting = index
	_buttons[index].get_node("Detail").text = "Listening..."
	_note.text = (
		"Press a new button. Click, Esc or Back cancels."
		if _group == 2
		else "Press a key. Click or Esc cancels."
	)


func handle(event: InputEvent) -> bool:
	if _waiting < 0:
		return false
	if event is InputEventMouseButton and event.is_pressed():
		_waiting = -1
		_refresh()
		return true
	if (
		(not event is InputEventKey and not event is InputEventJoypadButton)
		or not event.is_pressed()
		or event.is_echo()
	):
		return true
	var pad := event is InputEventJoypadButton
	var code: int = event.button_index if pad else event.keycode
	if (not pad and code == KEY_ESCAPE) or (pad and code == JOY_BUTTON_BACK):
		_waiting = -1
		_refresh()
		return true
	var index := _waiting + (7 if _group == 1 else 0)
	if pad != (_group == 2) or not GameData.controls.bind(index, code, pad):
		_note.text = (
			"Use D-pad left/right, A, B, X, LB, RB, RS or Start. Back cancels."
			if _group == 2
			else "Use a letter except W, Q, E, G, or 5 to 9, Shift, Space, Right, Tab, Backspace."
		)
		return true
	_waiting = -1
	GameData.save_settings()
	_refresh()
	return true
