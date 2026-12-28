extends Node2D
## One throw, one wheelie. Retry rebuilds the same little section of the jungle.

signal return_to_menu

const Actions := preload("res://scripts/ui/arcade_actions.gd")
const Menu := preload("res://scripts/ui/menu_style.gd")
const Bomber := preload("res://scripts/entities/enemy_monkey.gd")
const Socket := preload("res://scripts/entities/destructible_prop.gd")
const Banana := preload("res://scripts/entities/banana_projectile.gd")
const JUNGLE := preload("res://assets/bg/jungle.png")
const DECK := Rect2(125, 361, 240, 22)
const GROUND := Rect2(0, 420, 960, 120)
const BEAT := 30
const COUNT_IN := 3 * BEAT
const LIMIT := 300

var rider: Rider
var socket: Socket
var banana: Banana
var ticks := 0
var result := ""
var stopped := false
var _thrown := false
var _late := false
var _world: Node2D
var _hud := Node2D.new()
var _actions: Actions


# Use the campaign dash buffer, collision, targeting cone and launch velocity.
# Constrain the exercise to the first wheelie. Fire cannot substitute for it.
class Rider extends "res://scripts/entities/player.gd":
	var attempted := false

	func _read_inputs() -> Dictionary:
		var controls := super._read_inputs()
		controls.dash_just = controls.dash_just and not attempted
		attempted = attempted or controls.dash_just
		controls.move_x = 0.0
		controls.jump_just = false
		controls.jump_held = false
		controls.brake_held = false
		return controls

	func _update_aim_and_fire(_inp: Dictionary) -> void:
		pass


func _ready() -> void:
	SeatInput.register_gameplay_owner(self)
	SeatInput.seat_pause_pressed.connect(_toggle)
	SeatInput.seat_controller_disconnected.connect(_disconnect)
	SeatInput.seat_controller_reassigned.connect(_reconnect)
	AudioEngine.play_music("jungle")
	_hud.z_index = 100
	add_child(_hud)
	_hud.draw.connect(_draw_hud)
	_actions = Actions.new(
		278, _toggle, _restart, return_to_menu.emit, _reconnect, "Retry", "Practice"
	)
	add_child(_actions)
	_restart()


func _exit_tree() -> void:
	SeatInput.seat_pause_pressed.disconnect(_toggle)
	SeatInput.seat_controller_disconnected.disconnect(_disconnect)
	SeatInput.seat_controller_reassigned.disconnect(_reconnect)
	SeatInput.unregister_gameplay_owner(self)


func _platform(bounds: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = bounds.size
	col.shape = rect
	col.position = bounds.get_center()
	body.add_child(col)
	_world.add_child(body)


func _restart() -> void:
	if _world:
		_world.free()
		GameData.reset_run(0)
	Juice.reset()
	ticks = 0
	result = ""
	_thrown = false
	_late = false
	banana = null
	_world = Node2D.new()
	add_child(_world)
	_platform(GROUND)
	_platform(DECK)
	rider = Rider.new()
	rider.position = Vector2(200, DECK.position.y - 33)
	_world.add_child(rider)
	rider.set_process_unhandled_input(false)
	socket = Socket.new()
	socket.position = Vector2(530, 186)
	socket.prop_kind = "socket"
	socket.show_socket_points = false
	_world.add_child(socket)
	var ape := Bomber.new()
	ape.kind = "bomber"
	ape.position = Vector2(755, GROUND.position.y - 41)
	_world.add_child(ape)
	ape._sprite.region_rect = Rect2(0, 0, 81, 92)
	# Author only the initial approach. The regular Bomber winds up and throws.
	ape._rng.seed = 336
	ape.move_speed = ape._rng.randf_range(145.0, 175.0)
	ape._attack_timer = 0.0
	ape._jump_timer = 5.0
	_world.child_entered_tree.connect(_watch_throw)
	_stop(false)


func _watch_throw(child: Node) -> void:
	if child is Banana:
		banana = child
		banana.awards_points = false
		_thrown = true


func _physics_process(_delta: float) -> void:
	if stopped:
		return
	ticks += 1
	_hud.queue_redraw()
	if ticks <= COUNT_IN:
		SeatInput.consume_seat_controls(0)
		return
	if ticks == COUNT_IN + 1:
		_world.process_mode = PROCESS_MODE_INHERIT
	if is_instance_valid(banana) and not rider.attempted and banana.velocity.y > 0:
		_late = banana.position.y > rider.position.y
	if socket.is_socket_powered():
		result = "Crown powered!"
	elif (_thrown and not is_instance_valid(banana)) or ticks >= LIMIT:
		if GameData.act_parries > 0:
			result = "Parried! The bank missed."
		elif rider.attempted and _late:
			result = "Too late. Try a little sooner."
		elif rider.attempted:
			result = "Too early. Wait for the drop."
		else:
			result = "Missed. Wheelie as it drops."
	if result != "":
		_stop(true)


func _stop(value: bool) -> void:
	stopped = value
	var frozen := stopped or ticks <= COUNT_IN
	_world.process_mode = PROCESS_MODE_DISABLED if frozen else PROCESS_MODE_INHERIT
	SeatInput.clear_all_states()
	SeatInput.pause_overlay_active = stopped
	_actions.update_choices(stopped, result != "")
	_hud.queue_redraw()


func _toggle(_seat := -1) -> void:
	if result == "" and not SeatInput.reassign_mode:
		_stop(not stopped)


func _disconnect(_seat: int, _device: int) -> void:
	_stop(true)


func _reconnect(_seat: int, _device: int) -> void:
	# Leave the board frozen until the rider explicitly resumes or retries.
	_stop(true)


func _draw() -> void:
	draw_texture_rect(JUNGLE, Rect2(0, 0, 960, 480), false)
	draw_rect(Rect2(0, 0, 960, 480), Color(0.03, 0.05, 0.14, 0.32))
	for deck in [DECK, GROUND]:
		draw_rect(deck, Menu.INK)
		draw_rect(Rect2(deck.position, Vector2(deck.size.x, 6)), Menu.GOLD)
		draw_rect(deck, Color.BLACK, false, 3)
	for x in range(314, 360, 15):
		var stripe := Vector2(x, DECK.end.y - 5)
		draw_line(stripe, stripe + Vector2(8, -8), Menu.PAPER, 4)


func _line(y: int, copy: String, px: int, color := Menu.PAPER) -> void:
	_hud.draw_string(
		ThemeDB.fallback_font, Vector2(0, y), copy, HORIZONTAL_ALIGNMENT_CENTER, 960, px, color
	)


func _draw_hud() -> void:
	_hud.draw_rect(Rect2(0, 0, 960, 76), Menu.INK)
	_line(30, "WHEELIE PARRY     /     JUNGLE PRACTICE", 19, Menu.GOLD)
	_line(59, "Dash into the falling banana to power the Crown Socket.", 19)
	var keys := GameData.controls
	var wheel := keys.pad(3) + " or LT" if GameData.using_gamepad else keys.key(3)
	var pause := keys.pad(6) if GameData.using_gamepad else "Esc"
	_line(510, "Wheelie    %s           Pause    %s" % [wheel, pause], 20)
	if stopped:
		_hud.draw_rect(Rect2(0, 0, 960, 540), Color(0.03, 0.05, 0.15, 0.62))
		_hud.draw_rect(Rect2(164, 202, 632, 142), Menu.INK)
		if SeatInput.reassign_mode:
			_line(252, "Controller disconnected", 26, Menu.GOLD)
			_line(301, "Join with a new pad or press Enter for keyboard.", 19)
		else:
			_line(252, result if result != "" else "Paused", 27, Menu.GOLD)
	elif ticks < COUNT_IN:
		_line(470, "Get ready     %d" % ceili(float(COUNT_IN - ticks) / BEAT), 26, Menu.GOLD)
	elif rider.attempted:
		var copy := "On its way!" if GameData.act_parries > 0 else "Wheelie!"
		_line(470, copy, 24, Menu.GOLD)
	else:
		_line(470, "Dash as the banana reaches the stripes.", 21, Menu.GOLD)
