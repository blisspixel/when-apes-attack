extends Node2D

## Room illustration, animated machinery and playfield signage.

const GOLD := Color("ffda48")
const MINT := Color("50fce0")
const CORAL := Color("ff6557")
const INK := Color("080f24")
const MILK := Color("fff7dc")
const STEEL := Color("49628a")
const PIPE := Color("253d62")
const APE := preload("res://assets/sprites/monkey.png")

var _hud := Node2D.new()
var _font := FontVariation.new()
var _phase := 0.0
var _direction := 1
@onready var game = get_parent()


func _ready() -> void:
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.6
	_hud.z_index = 100
	_hud.draw.connect(_draw_overlay)
	add_child(_hud)


func _process(_delta: float) -> void:
	_phase = game.clock
	_direction = 1 if game.dispatch == game.EAST else -1
	queue_redraw()
	_hud.queue_redraw()


func _label(
	x: float, y: float, message: String, size: int, color: Color, layer: Node2D = self
) -> void:
	var point := Vector2(x - 480, y)
	layer.draw_string(_font, point, message, HORIZONTAL_ALIGNMENT_CENTER, 960, size, color)


func _draw() -> void:
	_factory()
	_dock(88, _direction == -1)
	_dock(872, _direction == 1)
	_belt(0, game.DECK, 300, GOLD)
	_belt(660, game.DECK, 300, GOLD)
	if game.trial in [game.Trial.TOY, game.Trial.HANDOFF]:
		_shelf()
	elif game.trial == game.Trial.STEAL:
		_steal_lift()
	_belt(0, game.FLOOR_Y, 422, STEEL)
	_belt(538, game.FLOOR_Y, 422, STEEL)
	_spill()
	_machine()


func _steal_lift() -> void:
	var lx: float = float(game._lift_x())
	var ly: float = float(game.lift_y)
	var active: bool = bool(game.lift_powered)
	var accent: Color = GOLD if active else STEEL
	for sx in [lx - 42.0, lx + 42.0]:
		draw_line(Vector2(sx, game.DECK + 10.0), Vector2(sx, game.FLOOR_Y), INK, 6.0)
		draw_line(Vector2(sx, game.DECK + 10.0), Vector2(sx, game.FLOOR_Y), PIPE, 2.5)
	draw_line(Vector2(480.0, 132.0), Vector2(lx, game.DECK + 4.0), INK, 6.0)
	draw_line(Vector2(480.0, 132.0), Vector2(lx, game.DECK + 4.0), accent, 2.5)
	var r := Rect2(lx - 46.0, ly, 92.0, 16.0)
	draw_rect(r, INK)
	draw_rect(Rect2(r.position + Vector2(3, 0), Vector2(r.size.x - 6, 5)), accent)
	draw_rect(Rect2(r.position + Vector2(3, 5), Vector2(r.size.x - 6, r.size.y - 8)), PIPE if not active else STEEL)
	_label(lx, ly + 31.0, "LIFT" if active else "LIFT (OFF)", 12, accent)


func _shelf() -> void:
	var r: Rect2 = game.SHELF
	draw_rect(r, INK)
	draw_rect(Rect2(r.position + Vector2(3, 0), Vector2(r.size.x - 6, 5)), GOLD)
	draw_rect(Rect2(r.position + Vector2(3, 5), Vector2(r.size.x - 6, r.size.y - 8)), STEEL)
	_label(r.get_center().x, r.end.y + 17, "PASS SHELF", 13, GOLD)


func _factory() -> void:
	draw_rect(Rect2(0, 0, 960, 540), INK)
	for y in range(55, 460, 4):
		var c := Color("284b67").lerp(Color("131932"), (y - 55) / 405.0)
		draw_rect(Rect2(0, y, 960, 4), c)
	for x in range(-20, 980, 100):
		draw_line(Vector2(x, 80), Vector2(x + 100, 260), PIPE, 10)
		draw_line(Vector2(x, 80), Vector2(x, 460), Color("182c4e"), 6)
		draw_rect(Rect2(x + 14, 310, 74, 103), Color("112341"))
		draw_rect(Rect2(x + 16, 312, 3, 100), PIPE)
		for i in range(4):
			draw_rect(Rect2(x + 29 + 13 * i, 328, 7, 5), Color("356786"))
	for y in [75, 369, 387]:
		draw_line(Vector2(0, y), Vector2(960, y), INK, 18)
		draw_line(Vector2(0, y - 2), Vector2(960, y - 2), PIPE, 12)
		for x in range(20, 960, 120):
			draw_rect(Rect2(x, y - 11, 9, 21), Color("172544"))
	for x in [224, 736]:
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(x - 31, 89),
					Vector2(x + 31, 89),
					Vector2(x + 120, 257),
					Vector2(x - 120, 257)
				]
			),
			Color("95fff31a")
		)
		draw_rect(Rect2(x - 42, 76, 84, 14), INK)
		draw_rect(Rect2(x - 32, 87, 64, 4), MILK)
	for x in [15, 945]:
		draw_line(Vector2(x, 65), Vector2(x, 465), INK, 28)
		draw_line(Vector2(x, 65), Vector2(x, 465), PIPE, 17)


func _dock(x: int, lit: bool) -> void:
	var color := MINT if lit else STEEL
	draw_rect(Rect2(x - 50, 124, 100, 136), INK)
	draw_rect(Rect2(x - 44, 158, 88, 102), Color(color, 0.22))
	for y in range(160, 260, 12):
		draw_rect(Rect2(x - 43, y, 86, 1), INK)
	_label(x, 147, "DISPATCH" if lit else "LOADING", 14, color)
	for dx in [-46, 41]:
		draw_rect(Rect2(x + dx, 158, 5, 102), color)
	if lit:
		for i in range(2):
			var y := 188 + i * 16 + 5 * sin(_phase * 5)
			draw_polyline(
				PackedVector2Array([Vector2(x - 18, y), Vector2(x, y + 10), Vector2(x + 18, y)]),
				MINT,
				6
			)


func _belt(x: float, y: float, width: float, accent: Color, moving := false) -> void:
	draw_rect(Rect2(x, y, width, 30), INK)
	draw_rect(Rect2(x, y, width, 4), accent)
	draw_rect(Rect2(x, y + 24, width, 3), PIPE)
	for i in range(12, int(width), 24):
		var center := Vector2(x + i, y + 14)
		draw_circle(center, 8, PIPE)
		draw_circle(center, 4, STEEL)
		var angle := _phase * 16 * _direction if moving else -0.7
		draw_line(center, center + Vector2.from_angle(angle) * 7, accent, 2)
	if moving:
		for i in range(0, int(width), 30):
			var dx := x + fposmod(i + _phase * 180 * _direction, width)
			draw_line(Vector2(dx, y), Vector2(dx, y + 4), INK, 5)


func _machine() -> void:
	var color := MINT if game.powered else GOLD
	var hub := Vector2(480, 106)
	draw_rect(Rect2(405, 58, 150, 92), INK)
	draw_rect(Rect2(411, 63, 138, 81), Color("315576"))
	for x in [420, 540]:
		draw_rect(Rect2(x - 3, 63, 6, 81), PIPE)
		var wire := PackedVector2Array(
			[
				Vector2(x, 132),
				Vector2(x, 172),
				Vector2(x + (x - 480) * 1.5, 172),
				Vector2(x + (x - 480) * 1.5, 260)
			]
		)
		draw_polyline(wire, INK, 10)
		draw_polyline(wire, MINT if game.powered else STEEL, 3)
		if game.powered:
			var pos := fposmod(_phase * 290, 218)
			for i in 3:
				var length := wire[i].distance_to(wire[i + 1])
				if pos < length:
					draw_circle(wire[i].move_toward(wire[i + 1], pos), 5, MILK)
					break
				pos -= length
	var frame := int(_phase * 5) % 4
	draw_texture_rect_region(APE, Rect2(hub.x - 32, 69, 64, 73), Rect2(0, frame * 92, 81, 92))
	if not game.shutter_closed():
		if game.trial == game.Trial.STEAL:
			_crown_socket(GOLD if bool(game.lift_powered) else MINT)
		if not game.powered:
			return
		if (game.trial == game.Trial.HANDOFF or game.trial == game.Trial.STEAL) and not game._belt_active():
			draw_dashed_line(Vector2(304, game.DECK + 6), Vector2(656, game.DECK + 6), CORAL, 4, 10)
			draw_rect(Rect2(415, 143, 130, 25), INK)
			_label(480, 161, "LIFT ON" if game.trial == game.Trial.STEAL else "BELT OPEN", 15, GOLD if game.trial == game.Trial.STEAL else CORAL)
			return
		var warn: bool = game._belt_warning()
		var line_col := CORAL if warn else MINT
		_belt(300, game.DECK, 360, line_col, true)
		draw_rect(Rect2(415, 143, 130, 25), INK)
		var status := "BELT WAIT" if warn else "BELT ONLINE"
		if game.trial == game.Trial.TOY:
			status = "OPEN DECK"
		elif game.coop_mode and game.powered_by >= 0:
			status = "P%d POWER" % (game.powered_by + 1)
		_label(480, 161, status, 15, line_col)
		for x in range(352, 650, 50):
			_arrow(x, 232, line_col)
		return
	draw_rect(Rect2(448, 149, 64, 139), INK)
	for y in range(154, 280, 13):
		draw_rect(Rect2(453, y, 54, 10), STEEL)
		draw_rect(Rect2(453, y + 6, 54, 4), PIPE)
	_crown_socket(color)
	for x in [330, 630]:
		draw_dashed_line(Vector2(x, 268), Vector2(x, 334), STEEL, 3, 7)


func _crown_socket(color: Color) -> void:
	var socket := Vector2(480 - 65 * _direction, game.DECK - 45)
	draw_line(socket, Vector2(480, socket.y), INK, 44)
	draw_circle(socket, 29, INK)
	draw_circle(socket, 23, color)
	for dx in [-10, 4]:
		draw_rect(Rect2(socket.x + dx, socket.y - 8, 7, 16), INK)
	draw_colored_polygon(
		PackedVector2Array(
			[
				socket + Vector2(-16, -30),
				socket + Vector2(-20, -46),
				socket + Vector2(-8, -39),
				socket + Vector2(0, -51),
				socket + Vector2(8, -39),
				socket + Vector2(20, -46),
				socket + Vector2(16, -30)
			]
		),
		color
	)


func _arrow(x: float, y: float, color: Color) -> void:
	draw_polyline(
		PackedVector2Array(
			[
				Vector2(x - 6 * _direction, y - 10),
				Vector2(x + 4 * _direction, y),
				Vector2(x - 6 * _direction, y + 10)
			]
		),
		color,
		5
	)


func _spill() -> void:
	if game.trial in [game.Trial.TOY, game.Trial.HANDOFF, game.Trial.STEAL]:
		_belt(422, game.FLOOR_Y, 116, GOLD if game.trial in [game.Trial.TOY, game.Trial.STEAL] else MINT)
		draw_rect(Rect2(352, 378, 256, 28), INK)
		var note := "HANDOFF LANE"
		if game.trial == game.Trial.TOY:
			note = "SAFE BAY   /   PASS WITH BRAKE"
		elif game.trial == game.Trial.STEAL:
			note = "STEAL POWER   /   BELT OR LIFT"
		_label(480, 397, note, 14, MINT)
		return
	draw_rect(Rect2(422, 445, 116, 47), CORAL)
	for x in range(430, 538, 15):
		draw_circle(Vector2(x, 445 + sin(_phase * 5 + x) * 3), 9, CORAL)
		draw_circle(Vector2(x, 445 - fposmod(x + _phase * 40, 28)), 2.5, GOLD)
	draw_rect(Rect2(352, 308, 256, 32), INK)
	_label(480, 330, "WHEELIE OR HOVER", 16, MILK)
	for x in [371, 589]:
		_arrow(x, 324, CORAL)
	for x in [200, 760]:
		for i in range(3):
			var y := 381 - i * 16 + 4 * sin(_phase * 3)
			draw_polyline(
				PackedVector2Array([Vector2(x - 13, y), Vector2(x, y - 7), Vector2(x + 13, y)]),
				MINT,
				4
			)


func _draw_overlay() -> void:
	var p: Vector2 = game.parcel
	if not game.carrier:
		if not game._parcel_airborne:
			p.y += sin(_phase * 4) * 4
		_hud.draw_rect(Rect2(p.x - 39, maxf(72, p.y - 45), 78, 25), INK)
		_label(p.x, maxf(90, p.y - 27), "PICK UP", 14, GOLD, _hud)
	if game.carrier and game.trial in [game.Trial.TOY, game.Trial.HANDOFF, game.Trial.STEAL]:
		var facing_dir: float = float(game.carrier.facing)
		var origin: Vector2 = game.carrier.position + Vector2(facing_dir * 24.0, -24.0)
		var v0 := Vector2(facing_dir * 315.0, -295.0)
		for i in range(1, 7):
			var t := i * 0.075
			var pt: Vector2 = origin + v0 * t + Vector2(0, 410.0 * t * t)
			if pt.x > 24.0 and pt.x < 936.0 and pt.y < float(game.FLOOR_Y):
				_hud.draw_circle(pt, 3.0, Color(GOLD, 0.72 - i * 0.08))
	if game._land_flash > 0.0:
		var prog: float = 1.0 - float(game._land_flash) / 0.45
		_hud.draw_arc(game._land_pos, 18.0 + prog * 44.0, 0.0, TAU, 24, Color(MINT, 1.0 - prog), 3.0)
	var squash: float = float(game._parcel_squash)
	var sx := 1.0 + squash * 1.4
	var sy := 1.0 - squash * 0.9
	_hud.draw_set_transform(p, 0.0, Vector2(sx, sy))
	_hud.draw_rect(Rect2(-21, -17, 42, 34), INK)
	_hud.draw_rect(Rect2(-18, -14, 36, 28), GOLD)
	_hud.draw_rect(Rect2(-4, -14, 8, 28), Color("e58a32"))
	_hud.draw_rect(Rect2(-15, 1, 11, 8), MILK)
	_hud.draw_set_transform(Vector2.ZERO, 0.0)
	if game.trial in [game.Trial.HANDOFF, game.Trial.STEAL]:
		for rider in game.riders:
			var g_left: float = float(game._belt_grace[rider.player_id])
			if g_left > 0.0 and (not rider.is_on_floor() or not game._belt_active()):
				var g_dir: float = float(game._belt_grace_dir[rider.player_id])
				if g_dir != 0.0:
					var base: Vector2 = rider.position + Vector2(-g_dir * 14.0, 24.0)
					var streak: float = 32.0 * (g_left / 0.12)
					_hud.draw_line(base, base + Vector2(-g_dir * streak, 0.0), Color(MINT, 0.85), 4.0)
					_hud.draw_line(base + Vector2(0.0, -5.0), base + Vector2(-g_dir * streak * 0.7, -5.0), Color(GOLD, 0.75), 2.5)
	for rider in game.riders:
		if rider.jet_fuel < 99:
			var bar: Vector2 = rider.position + Vector2(-23, 37)
			_hud.draw_rect(Rect2(bar, Vector2(46, 5)), INK)
			_hud.draw_rect(Rect2(bar, Vector2(46 * rider.jet_fuel / 100, 4)), MINT)
		if rider.get_dash_cooldown() > 0:
			var meter: Vector2 = rider.position + Vector2(-23, 42)
			var recharge: float = 1.0 - rider.get_dash_cooldown() / 0.88
			_hud.draw_rect(Rect2(meter, Vector2(46, 5)), INK)
			_hud.draw_rect(Rect2(meter, Vector2(46 * recharge, 4)), GOLD)
	_hud.draw_rect(Rect2(0, 0, 960, 58), INK)
	_hud.draw_rect(Rect2(0, 55, 960, 3), GOLD)
	var title := "SPECIAL DELIVERY"
	if game.trial == game.Trial.TOY:
		title = "LOADING BAY"
	elif game.trial == game.Trial.HANDOFF:
		title = "HANDOFF LINE"
	elif game.trial == game.Trial.STEAL:
		title = "POWER STEAL"
	_label(112, 24, "BANANA PLANT", 14, GOLD, _hud)
	_label(112, 45, title, 18, MILK, _hud)
	var tip := "Shoot a banana toward the crown"
	if game.trial == game.Trial.TOY:
		tip = "Toss with Brake or pass across the room" if game.carrier else "Pick up the box and land it at Dispatch"
	elif game.trial == game.Trial.HANDOFF:
		tip = "Fast belt cycles above, or pass cleanly below"
	elif game.trial == game.Trial.STEAL:
		tip = "Shoot a banana to steal power between belt and lift"
	elif game.carrier and game.carrier.position.y > 300:
		var seat: int = game.carrier.player_id
		var scheme := GameData.controls
		var key := scheme.pad(2) if SeatInput.is_seat_using_gamepad(seat) else scheme.key(2, seat)
		var verb := "Tap" if scheme.toggle[seat] else "Hold"
		tip = "%s %s to hover to the dock" % [verb, key]
	elif game.powered:
		tip = "Ride the belt to dispatch" if game.carrier else "Pick up the parcel"
	if game.trial in [game.Trial.SWITCH, game.Trial.OPEN]:
		tip = "Reach the lit dock" if game.carrier else "Pick up the parcel"
	_label(486, 35, tip, 19 if game.trial in [game.Trial.TOY, game.Trial.HANDOFF] else 20, MINT if game.powered else MILK, _hud)
	if game.trial == game.Trial.TOY:
		_label(748, 34, "LAND %d" % game.landings, 20, GOLD, _hud)
		_label(874, 35, "PASS %d" % game.passes, 20, MINT, _hud)
	else:
		_label(748, 34, "%d / 3" % game.delivered, 23, GOLD, _hud)
		_label(874, 35, "%05.2f s" % game.elapsed, 22, MILK, _hud)
	var controls := GameData.controls.hints(game.coop_mode, GameData.using_gamepad)
	if game.trial in [game.Trial.TOY, game.Trial.HANDOFF, game.Trial.STEAL]:
		var scheme := GameData.controls
		var toss := scheme.pad(4) if GameData.using_gamepad else scheme.pair_key(4, game.coop_mode)
		controls = "Toss   %s     |     %s" % [toss, controls]
	_label(480, 523, controls, 16, MILK, _hud)
	if game.state != game.State.RUNNING:
		_results()


func _team_credits() -> void:
	_hud.draw_rect(Rect2(230, 235, 500, 91), Color("142644"))
	_label(303, 258, "PARCEL", 14, MILK, _hud)
	_label(303, 286, "POWERED", 14, MILK, _hud)
	_label(303, 314, "DELIVERED", 14, MILK, _hud)
	for leg in game.LOADS:
		var x: int = 425 + leg * 120
		_label(x, 258, "%02d" % (leg + 1), 15, MILK, _hud)
		if leg < game.credits.size():
			var record: Dictionary = game.credits[leg]
			_credit(x, 286, record.power, "OPEN" if game.trial == game.Trial.OPEN else "BYPASS")
			_credit(x, 314, record.delivery, "-")
		elif leg == game.delivered:
			_credit(x, 286, game.powered_by, "-")
			var status := "IN TRANSIT" if game.carrier else "WAITING"
			_label(x, 314, status, 13, MILK, _hud)


func _credit(x: int, y: int, seat: int, fallback: String) -> void:
	if seat < 0:
		_label(x, y, fallback, 14, MILK, _hud)
	else:
		_label(x, y, "P%d" % (seat + 1), 17, GOLD if seat == 0 else MINT, _hud)


func _results() -> void:
	_hud.draw_rect(Rect2(0, 0, 960, 540), Color("080f24be"))
	var extra := 56 if game.coop_mode and not SeatInput.reassign_mode else 0
	var panel := Rect2(185, 148 - extra, 590, 244 + extra * 2)
	_hud.draw_rect(panel, INK)
	_hud.draw_rect(panel, GOLD, false, 3)
	if SeatInput.reassign_mode:
		_label(480, 234, "P%d PAD DISCONNECTED" % (SeatInput.disconnected_seat + 1), 25, GOLD, _hud)
		_label(480, 293, "Press A on a new pad or Enter for keyboard.", 18, MILK, _hud)
		return
	var done: bool = game.state == game.State.DELIVERED
	var title := "ALL THREE DELIVERED" if done else ("LOADING BAY PAUSED" if game.trial == game.Trial.TOY else "DELIVERY PAUSED")
	_label(480, 201 - extra, title, 27, GOLD, _hud)
	var status := (
		"%d landings     /     %d passes" % [game.landings, game.passes]
		if game.trial == game.Trial.TOY
		else "%05.2f s     /     %d charges     /     %d spills"
		% [game.elapsed, game.charges, game.spills]
	)
	_label(480, 238 - extra, status, 19, MILK, _hud)
	var info := "Roll into the parcel, then reach the lit dock."
	if game.trial == game.Trial.TOY:
		info = "No clock here. Toss with Brake or pass across the shelf."
	elif done:
		info = "%d POINTS      /      BEST  %d" % [game.score(), game.best_score]
		if game.trial != game.Trial.NORMAL:
			info = "Dispatch received all three parcels."
	_label(480, 277 - extra, info, 21, MINT, _hud)
	if game.coop_mode:
		_team_credits()
	_label(480, 378 + extra, "Left / Right     Select with A or Enter", 14, MILK, _hud)
