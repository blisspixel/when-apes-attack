extends RefCounted
## Bind gameplay inputs only. Keep menus, the camp game and the controller
## reassignment screen usable even when someone trades the A and Start buttons.

const KEYS := [
	KEY_A,
	KEY_D,
	KEY_SPACE,
	KEY_SHIFT,
	KEY_S,
	KEY_RIGHT,
	KEY_P,
	KEY_J,
	KEY_L,
	KEY_I,
	KEY_O,
	KEY_K,
	KEY_U
]
const ACTIONS := ["move_left", "move_right", "jump", "dash", "brake", "shoot_right", "pause_game"]
const BUTTONS := [
	JOY_BUTTON_DPAD_LEFT,
	JOY_BUTTON_DPAD_RIGHT,
	JOY_BUTTON_A,
	JOY_BUTTON_LEFT_SHOULDER,
	JOY_BUTTON_B,
	JOY_BUTTON_RIGHT_STICK,
	JOY_BUTTON_START,
	JOY_BUTTON_X,
	JOY_BUTTON_RIGHT_SHOULDER
]
const GLYPHS := ["D-pad left", "D-pad right", "A", "LB", "B", "RS click", "Start", "X", "RB"]
const TASKS := [
	"Left",
	"Right",
	"Jump / hover",
	"Wheelie / item",
	"Brake / drift",
	"Fire / serve",
	"Pause",
	"Previous weapon",
	"Next weapon"
]

var keys: Array = KEYS.duplicate()
var buttons: Array = BUTTONS.duplicate()
var toggle := [false, false]
var reduced := false
var _hover := [false, false]


func accepts(code: int, pad: bool) -> bool:
	if pad:
		return code in BUTTONS
	if code in [KEY_SHIFT, KEY_SPACE, KEY_RIGHT, KEY_TAB, KEY_BACKSPACE]:
		return true
	if code >= KEY_5 and code <= KEY_9:
		return true
	return code >= KEY_A and code <= KEY_Z and code not in [KEY_Q, KEY_E, KEY_G, KEY_W]


func _valid(candidate: Variant, defaults: Array, pad: bool) -> Array:
	if candidate is Array and candidate.size() == defaults.size():
		var used := {}
		for code in candidate:
			if not code is int or not accepts(code, pad) or used.has(code):
				return defaults.duplicate()
			used[code] = true
		return candidate.duplicate()
	return defaults.duplicate()


func restore(cfg: ConfigFile) -> void:
	keys = _valid(cfg.get_value("controls", "keys", KEYS), KEYS, false)
	buttons = _valid(cfg.get_value("controls", "buttons", BUTTONS), BUTTONS, true)
	for i in 2:
		var setting: Variant = cfg.get_value("controls", "hover_%d" % i, false)
		toggle[i] = setting is bool and setting
	var calm: Variant = cfg.get_value("controls", "reduced_motion", false)
	reduced = calm is bool and calm
	apply()


func store(cfg: ConfigFile) -> void:
	cfg.set_value("controls", "keys", keys)
	cfg.set_value("controls", "buttons", buttons)
	for i in 2:
		cfg.set_value("controls", "hover_%d" % i, toggle[i])
	cfg.set_value("controls", "reduced_motion", reduced)


func apply() -> void:
	clear()
	for i in ACTIONS.size():
		var action: String = ACTIONS[i]
		Input.action_release(action)
		InputMap.action_erase_events(action)
		var codes := [keys[i]]
		if i == 2:
			codes.append(KEY_W)
		if i == 6:
			codes.append(KEY_ESCAPE)
		for code in codes:
			var event := InputEventKey.new()
			event.keycode = code
			InputMap.action_add_event(action, event)


func bind(index: int, code: int, pad: bool) -> bool:
	var layout := buttons if pad else keys
	if not accepts(code, pad) or index < 0 or index >= layout.size():
		return false
	var previous := layout.find(code)
	if previous >= 0:
		layout[previous] = layout[index]
	layout[index] = code
	apply()
	return true


func logical_button(code: int) -> int:
	var index := buttons.find(code)
	return BUTTONS[index] if index >= 0 else code


func key(index: int, seat := 0) -> String:
	return OS.get_keycode_string(keys[index + 7 * seat] if index < 6 else keys[index])


func pad(index: int) -> String:
	return GLYPHS[BUTTONS.find(buttons[index])]


func pair_key(index: int, pair: bool) -> String:
	if index == 6:
		return key(6)
	if index == 0:
		var move := key(0) + "/" + key(1)
		return move + " + " + key(0, 1) + "/" + key(1, 1) if pair else move
	return key(index) + " + " + key(index, 1) if pair else key(index)


func hints(pair: bool, controller: bool, cup := false) -> String:
	var move := "Stick" if controller else pair_key(0, pair)
	var hover := pad(2) if controller else pair_key(2, pair)
	var wheel := pad(3) if controller else pair_key(3, pair)
	var shot := "RT" if controller else pair_key(5, pair)
	var pause := pad(6) if controller else "Esc"
	if cup:
		return (
			"Lob   %s      Hover   %s      Drive   %s      Pause   %s" % [move, hover, wheel, pause]
		)
	return (
		"Roll   %s     Fire   %s     Hover   %s     Wheelie   %s     Pause   %s"
		% [move, shot, hover, wheel, pause]
	)


func clear() -> void:
	_hover.fill(false)


func hover(seat: int, pressed: bool, held: bool, landed: bool, stop: bool) -> bool:
	if not toggle[seat]:
		return held
	if landed or stop:
		_hover[seat] = false
	if pressed and not stop:
		_hover[seat] = not _hover[seat]
	return _hover[seat]
