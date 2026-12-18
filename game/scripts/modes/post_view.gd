extends Node2D

const Art := preload("res://scripts/modes/kart_art.gd")
const INK := Color("16172f")
const GOLD := Color("ffda46")
const PAPER := Color("fff8da")
const MINT := Color("85ffe2")
const RED := Color("e94735")
const BLUE := Color("456188")
const FLOOR := 429.0
const PLANT := preload("res://assets/bg/inside_bp.png")
const SKY := [
	preload("res://assets/bg/jungle.png"),
	preload("res://assets/bg/forest.png"),
	preload("res://assets/bg/future.png"),
	PLANT,
	PLANT,
	preload("res://assets/bg/outside_bp.png"),
	preload("res://assets/bg/boss_arena.png")
]
const NAMES := [
	"STAMP SCHOOL",
	"DEEP FOREST",
	"LAST TRAM",
	"SORTING OFFICE",
	"BANANALATOR 336",
	"ORBITAL LIFT",
	"KING'S DECK",
	"HOME FLIGHT",
	"SIGNED FOR"
]
const JOBS := [
	"Fire on a crate to stamp it. Jump for extra height or take the stairs.",
	"Get under three falling route cards before they hit the net.",
	"Jump to hand your route card to the conductor.",
	"Stamp the marked crate to return cargo. Climb to the exit.",
	"Stand by the numbered clutch. Fire as the box passes through.",
	"Jump up seven decks. The net follows the leading rider.",
	"Fire beside three bolts to turn the King's sign into a ramp.",
	"Climb with Jump. Fly through your three numbered beacons.",
	"Fig got her bench back."
]
@onready var g = get_parent()


func _process(_dt: float) -> void:
	queue_redraw()


func _box(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


func _word(x: float, y: float, s: String, px := 17, c := PAPER) -> void:
	draw_string(
		ThemeDB.fallback_font, Vector2(x - 480, y), s, HORIZONTAL_ALIGNMENT_CENTER, 960, px, c
	)


func _head(x: float, y: float, id: int, k: float) -> void:
	draw_set_transform(Vector2(x, y), 0, Vector2.ONE * k)
	Art.pilot(self, id, true)
	draw_set_transform(Vector2.ZERO, 0)


func _draw() -> void:
	if g.stop < g.Stop.FLIGHT:
		var drift := float(g.camera) * 0.16
		draw_texture_rect(SKY[g.stop], Rect2(0, -68 + drift, 960, 608), false, Color("b3bbdb"))
		_box(0, 0, 960, 480, Color("13172f50"))
	else:
		_sky()
	_ground()
	match g.stop:
		g.Stop.SCHOOL, g.Stop.CLERK:
			_stairs()
		g.Stop.FOREST:
			_forest()
		g.Stop.TRAM:
			_tram()
		g.Stop.REVERSE:
			_factory()
		g.Stop.LIFT:
			_lift()
		g.Stop.SIGN:
			_sign()
		g.Stop.FLIGHT:
			_gates()
		g.Stop.HOME:
			draw_set_transform(Vector2(480, 466))
			Art.bench(self)
			draw_set_transform(Vector2.ZERO)
	for r in g.riders:
		_rider(r)
	_hud()


func _ground() -> void:
	if g.stop >= g.Stop.FLIGHT or g.camera > 47:
		return
	var y := FLOOR + float(g.camera)
	_box(0, y, 960, 55, INK)
	_box(0, y + 5, 960, 38, BLUE)
	_box(0, y + 28, 960, 15, Color("293d62"))
	for i in 25:
		var x := i * 40
		draw_line(
			Vector2(x, y + 6), Vector2(x + 14, y + 25), GOLD if g.stop == g.Stop.SIGN else INK, 9
		)


func _crate(x: float, y: float, i: int) -> void:
	var active: bool = g.stamp == i
	if i == 0:
		y -= 12
	_box(x - 88, y, 176, 76, INK)
	_box(x - 83, y + 5, 166, 66, Color("964633"))
	for side in [-1, 1]:
		draw_line(
			Vector2(x + side * 77, y + 64), Vector2(x - side * 77, y + 11), Color("e9a54d"), 10
		)
	_box(x - 32, y + 12, 64, 48, INK)
	_box(x - 28, y + 16, 56, 40, MINT if active else PAPER)
	_word(x, y + 44, "UP" if active else str(i + 1), 22, INK)
	if active:
		_box(x - 74, y - 7, 148, 10, MINT)
		for dx in [-54, 0, 54]:
			draw_polyline(
				PackedVector2Array(
					[
						Vector2(x + dx - 8, y - 14),
						Vector2(x + dx, y - 25),
						Vector2(x + dx + 8, y - 14)
					]
				),
				MINT,
				5
			)


func _stairs() -> void:
	for i in 3:
		var x: float = g.PADS[i]
		var y: float = FLOOR - g.LEVELS[i]
		_box(x - 80, y, 160, 441 - y, INK)
		_box(x - 74, y, 148, 433 - y, BLUE)
		_crate(x, y, i)
	_box(718, 183, 206, 251, INK)
	_box(725, 191, 192, 242, BLUE)
	for i in 6:
		_box(732, 205 + i * 37, 174, 8, INK)
	_box(777, 246, 93, 40, GOLD)
	_word(824, 273, "EXIT >", 20, INK)
	if g.stop == g.Stop.CLERK:
		_clerk()
	else:
		_box(67, 158, 200, 86, INK)
		_word(167, 191, "POSTMARK" if g.stamps_enabled else "STAIRS", 22, GOLD)
		_word(167, 219, "One stamp to share" if g.stamps_enabled else "No stamp today", 16)


func _clerk() -> void:
	var x: float = g.PADS[g.target]
	var y: float = FLOOR - g.LEVELS[g.target]
	_box(48, 92, 120, 56, INK)
	_head(108, 110, 4, 0.56)
	_word(108, 140, "CLERK", 15, GOLD)
	if g.cycle < 2.2:
		for i in 8:
			_box(x - 4, 72 + i * (y - 72) / 8, 8, 14, GOLD)
		_box(x - 62, y - 67, 124, 40, INK)
		_word(x, y - 40, "DROP %d" % (g.target + 1), 20, GOLD)
		_box(x - 62, y - 23, 124 * (1 - g.cycle / 2.2), 7, GOLD)
	var drop := clampf((g.cycle - 1.55) / 0.65, 0, 1)
	var height := lerpf(82, y - 27, drop * drop)
	if g.returned:
		height -= (g.cycle - 2.2) * 510
	_envelope(x, height, MINT if g.returned else GOLD)


func _envelope(x: float, y: float, c: Color) -> void:
	_box(x - 39, y - 26, 78, 52, INK)
	_box(x - 34, y - 21, 68, 42, c)
	draw_polyline(
		PackedVector2Array([Vector2(x - 34, y - 21), Vector2(x, y + 3), Vector2(x + 34, y - 21)]),
		INK,
		4
	)
	draw_circle(Vector2(x, y + 4), 8, RED)


func _forest() -> void:
	var x: float = g.DROPS[g.lane]
	# The tangled arms of the Vine-Stalker point at the current delivery.
	var perch := Vector2(803 if x < 480 else 153, 133)
	for i in [-1, 1]:
		var end := Vector2(perch.x + i * 74, 63)
		draw_line(perch, end, INK, 18)
		draw_line(perch, end, MINT, 7)
		draw_circle(end, 13, INK)
	draw_line(perch, Vector2(x, 84), INK, 9)
	draw_line(perch, Vector2(x, 84), MINT, 4)
	draw_circle(perch, 48, INK)
	_head(perch.x, perch.y, 2, 0.69)
	_box(perch.x - 77, 175, 154, 27, INK)
	_word(perch.x, 194, "VINE-STALKER", 15, MINT)
	_box(x - 69, FLOOR - 7, 138, 9, MINT)
	for i in 6:
		_box(x - 2, FLOOR - 31 - 47 * i, 5, 13, MINT)
	var y: float = FLOOR - g.parcel_h()
	draw_arc(Vector2(x, y - 18), 44, PI, TAU, 24, PAPER, 6)
	for side in [-1, 1]:
		draw_line(Vector2(x + side * 44, y - 18), Vector2(x + side * 25, y), PAPER, 3)
	_envelope(x, y, GOLD)
	_word(480, 458, "Route cards    %d / 3" % g.catches, 19)


func _tram() -> void:
	var x: float = g.tram_x()
	for y in [89, 97]:
		_box(0, y, 960, 5, INK)
	draw_line(Vector2(x, 94), Vector2(x + 47, 134), INK, 9)
	draw_line(Vector2(x + 47, 134), Vector2(x, 168), INK, 9)
	_box(x - 97, 156, 194, 144, INK)
	_box(x - 90, 163, 180, 130, RED)
	_box(x - 90, 250, 180, 19, GOLD)
	for dx in [-78, -26, 26]:
		_box(x + dx, 179, 47, 58, INK)
		_box(x + dx + 4, 183, 39, 50, BLUE)
	_head(x - 3, 213, 3, 0.48)
	_box(x - 50, 267, 100, 31, INK)
	_word(x, 289, "FIG   /   9", 17, GOLD)
	_box(x - 76, 301, 152, 7, MINT)
	_word(480, 458, "Delivered   %d / %d" % [g.cargo, g.riders.size()], 18)


func _factory() -> void:
	var x: float = g.belt_x
	var clutch: float = g.CLUTCHES[g.parcels]
	var engaged: bool = g.stripping
	var ok: bool = g.in_clutch(x) and not engaged
	var shade := MINT if engaged or ok else GOLD
	# The exit bin fills with the three orange boards in delivery order.
	_box(40, 83, 137, 227, INK)
	_box(49, 141, 119, 154, BLUE)
	_word(108, 119, "LIFT   %d/3" % g.parcels, 18, MINT)
	for i in g.parcels:
		_slat(108, 247 - 42 * i)
	# Feed roller and removable signature plate.
	_box(780, 84, 143, 228, INK)
	_box(788, 92, 127, 213, Color("93648f"))
	_word(851, 122, "336", 24)
	for side in [-1, 1]:
		var axis := Vector2(850, 215 + side * 45)
		draw_circle(axis, 45, INK)
		draw_circle(axis, 35, BLUE)
		for i in 5:
			draw_circle(axis + Vector2.from_angle(i * TAU / 5 + side * x / 30) * 24, 6, shade)
		draw_circle(axis, 9, PAPER)
	_box(193, 87, 573, 61, INK)
	var label := "WAIT FOR THE BOX"
	if engaged:
		label = "<   REVERSE   <"
	elif ok:
		label = (
			"FIRE NOW" if g.riders.any(func(r): return g.in_clutch(r.x)) else "GET TO THE CLUTCH"
		)
	_word(480, 125, label, 24, shade)
	_box(70, 268, 824, 40, INK)
	for i in 19:
		draw_circle(Vector2(93 + i * 43, 288), 13, BLUE)
		_word(93 + i * 43, 294, "<" if engaged else ">", 17, shade)
	_box(clutch - g.REACH, 309, 2 * g.REACH, 118, Color("102038bb"))
	for side in [-1, 1]:
		var edge: float = clutch + g.REACH * side
		_box(edge - 3, 180, 6, 88, shade)
		_box(minf(edge, edge - side * 18), 180, 18, 7, shade)
		_box(edge - 3, 309, 6, 119, shade)
	_box(clutch - g.REACH, FLOOR, 2 * g.REACH, 38, shade)
	_word(clutch, 454, "CLUTCH  %d" % (g.parcels + 1), 18, INK)
	_box(x - 56, 192, 112, 76, INK)
	_slat(x, 230)
	if not engaged:
		_box(x - 37, 205, 74, 51, PAPER)
		_word(x, 238, "KING", 21, RED)
	else:
		_word(x, 237, "FIG", 19, INK)


func _slat(x: float, y: float) -> void:
	_box(x - 51, y - 17, 102, 34, INK)
	_box(x - 47, y - 13, 94, 26, Color("ff782e"))
	_box(x - 47, y - 13, 94, 5, GOLD)
	for side in [-1, 1]:
		draw_circle(Vector2(x + side * 39, y), 3, INK)


func _lift() -> void:
	for x in [92, 875]:
		_box(x - 12, 45, 24, 430, INK)
		for i in 12:
			_box(x - 5, 33 + fmod(i * 40 + g.camera, 440), 10, 18, BLUE)
	_box(776, 97, 151, 63, INK)
	# The Warden's winch moves with the odd decks.
	var pulley := Vector2(850 + 30 * sin(g.age * 1.4), 197)
	for side in [-1, 1]:
		draw_line(Vector2(850 + side * 52, 154), pulley, INK, 10)
	draw_circle(pulley, 26, INK)
	draw_circle(pulley, 16, GOLD)
	draw_arc(pulley + Vector2(0, 34), 16, -0.22, PI * 1.5, 14, INK, 8)
	_head(851, 113, 4, 0.52)
	_word(851, 150, "WARDEN", 15, GOLD)
	for i in range(1, g.TOP + 1):
		var x: float = g.lift_x(i, g.age)
		var y: float = FLOOR - 82 * i + g.camera
		if y < 35 or y > 466:
			continue
		_box(x - 109, y, 218, 34, INK)
		_box(x - 105, y + 3, 210, 6, MINT if i == g.TOP else GOLD)
		for side in [-1, 1]:
			_box(x + side * 79 - 21, y + 16, 42, 8, BLUE)
		_word(x, y + 28, "EXIT" if i == g.TOP else str(i), 16)
	if g.camera > 24:
		_box(0, 451, 960, 7, MINT)


func _sign() -> void:
	# The King hung the boards in pairs. Each pair falls into its ramp socket.
	draw_colored_polygon(
		PackedVector2Array([Vector2(793, 365), Vector2(948, 365), Vector2(872, 182)]),
		Color("c68a46")
	)
	_box(55, 180, 20, 249, INK)
	if false not in g.bolts:
		draw_set_transform(Vector2(151, FLOOR), 0, Vector2.ONE * 0.78)
		Art.bench(self)
		draw_set_transform(Vector2.ZERO)
		_box(84, 303, 134, 40, INK)
		_word(151, 330, "FIG    /    9", 20, GOLD)
	for i in 5:
		draw_circle(Vector2(62 + cos(i * 1.25) * 30, 160 + sin(i * 1.25) * 28), 32, Color("278a67"))
	for side in [-1, 1]:
		draw_polyline(
			PackedVector2Array(
				[Vector2(860, 153), Vector2(860 + side * 55, 143), Vector2(860 + side * 52, 111)]
			),
			INK,
			22
		)
		draw_circle(Vector2(860 + side * 52, 111), 14, GOLD)
	_head(860, 122, 5, 0.93)
	for i in 3:
		if not g.bolts[i]:
			var bolt: float = g.BOLTS[i]
			_box(bolt - 3, 164, 6, 250, INK)
			draw_circle(Vector2(bolt, 389), 24, INK)
			draw_circle(Vector2(bolt, 389), 18, GOLD)
			_word(bolt, 396, str(i + 1), 20, INK)
		for j in 2:
			var index := i * 2 + j
			var x: float = 370 + index * 92 if g.bolts[i] else g.BOLTS[i] + (j - 0.5) * 90
			var y: float = (
				FLOOR - (x - 320) * 0.31 + 41 if g.bolts[i] else 135 + sin(index * 5) * 12
			)
			draw_set_transform(Vector2(x, y), -0.30 if g.bolts[i] else cos(index * 3.0) * 0.10)
			_box(-49, -41, 98, 82, INK)
			_box(-45, -37, 90, 74, RED)
			_word(0, 20, "ATTACK"[index], 54, PAPER)
			draw_set_transform(Vector2.ZERO, 0)


func _sky() -> void:
	_box(0, 0, 960, 540, INK)
	for i in 65:
		var speed := 0.0 if GameData.controls.reduced else (i % 4 + 1) * 55.0
		var x := fposmod(i * 127 - g.age * speed, 970)
		_box(x, 63 + (i * 43) % 398, 3 + speed / 42, 3, PAPER)
	draw_circle(Vector2(860, 132), 135, BLUE)
	draw_circle(Vector2(887, 101), 119, Color("254261"))
	draw_circle(Vector2(864, 114), 25, Color("151c34"))


func _gates() -> void:
	for r in g.riders:
		if r.done:
			continue
		var x: float = g.gate_x()
		var y: float = FLOOR - g.HEIGHTS[r.rings]
		var color: Color = GOLD if r.seat == 0 else MINT
		var offset: float = (-15 if r.seat == 0 else 15) if g.pair else 0
		_box(x + offset - 6, y - 75, 12, 27, color)
		_box(x + offset - 6, y + 48, 12, 27, color)
		_word(x + offset, y + 7, str(r.seat + 1), 20, color)
		_word(260 + r.seat * 430, 456, "P%d   /   %d of 3" % [r.seat + 1, r.rings], 18, color)


func _pod(x: float, y: float, seat: int, paint: Color) -> void:
	var center := Vector2(x, y - 6)
	draw_circle(center, 34, INK)
	draw_circle(center, 31, paint)
	draw_circle(center, 27, BLUE)
	_head(x, y - 9, seat, 0.46)
	for i in 2:
		var py := y + 4 + i * 12
		_box(x - 74, py, 43, 7, paint)
		_box(x - 57, py, 23, 4, PAPER)
		_box(x - 46, py - 2, 10, 10, BLUE)
	var hull := PackedVector2Array(
		[
			Vector2(x - 41, y - 3),
			Vector2(x + 31, y - 3),
			Vector2(x + 52, y + 7),
			Vector2(x + 22, y + 24),
			Vector2(x - 30, y + 24)
		]
	)
	draw_colored_polygon(hull, paint)
	hull.append(hull[0])
	draw_polyline(hull, INK, 4)
	_box(x - 29, y + 7, 50, 6, INK)
	_box(x + 27, y + 4, 9, 6, PAPER)


func _rider(r) -> void:
	if g.stop == g.Stop.HOME:
		return
	var x: float = r.x
	var y: float = FLOOR - r.h + g.camera
	var paint: Color = GOLD if r.seat == 0 else MINT
	if g.stop == g.Stop.FLIGHT:
		if r.done:
			return
		_pod(x, y, r.seat, paint)
		y += 24
	else:
		if r.seat == 1 and absf(g.riders[0].x - x) < 48 and absf(g.riders[0].h - r.h) < 39:
			x = clampf(x - 34, 34, 926)
		Art.kart(self, Transform2D(0, Vector2(0.42, 0.42), 0, Vector2(x, y)), r.seat, true)
	var label := "P%d" % (r.seat + 1)
	if r.stunned > 0:
		label = "STUCK"
	elif r.done or (g.stop == g.Stop.TRAM and r.rings):
		label = "OK"
	var w := 68 if r.stunned > 0 else 38
	_box(x - w * 0.5, y - 87, w, 24, INK)
	_word(x, y - 69, label, 15, paint)


func _hud() -> void:
	_box(0, 0, 960, 57, INK)
	_word(107, 34, NAMES[g.stop], 17, GOLD)
	var job: String = JOBS[g.stop]
	if not g.stamps_enabled and g.stop in [g.Stop.SCHOOL, g.Stop.CLERK]:
		job = (
			"Jump up the stairs. Keep clear of the marked drop."
			if g.stop == g.Stop.CLERK
			else "Jump from crate to crate to reach the exit."
		)
	if g.stop == g.Stop.SIGN and false not in g.bolts:
		job = "The bench is under Fig's tree. Roll up the sign to take off!"
	_word(514, 34, job, 16)
	_word(897, 34, "%05.2f s" % g.clock, 17, MINT)
	_box(0, 474, 960, 66, INK)
	var c = GameData.controls
	var pad := GameData.using_gamepad
	var move: String = "Stick" if pad else c.pair_key(0, g.pair)
	var jump: String = c.pad(2) if pad else c.pair_key(2, g.pair)
	var fire: String = "RT" if pad else c.pair_key(5, g.pair)
	var pause: String = c.pad(6) if pad else "Esc"
	var line := (
		"Roll   %s       Jump   %s       Fire   %s       Pause   %s" % [move, jump, fire, pause]
	)
	match g.stop:
		g.Stop.FLIGHT:
			var brake: String = c.pad(4) if pad else c.pair_key(4, g.pair)
			line = "Climb   %s       Cut thrust   %s       Pause   %s" % [jump, brake, pause]
		g.Stop.REVERSE:
			line = "Roll   %s       Fire   %s       Pause   %s" % [move, fire, pause]
		g.Stop.LIFT, g.Stop.TRAM:
			line = "Roll   %s       Jump   %s       Pause   %s" % [move, jump, pause]
		g.Stop.FOREST:
			line = "Roll   %s       Pause   %s" % [move, pause]
		g.Stop.HOME:
			_word(480, 513, "Last Post    /    Eight dispatches delivered", 18, MINT)
	if g.stop != g.Stop.HOME:
		_word(480, 498, line, 16)
	var hint: String = "Last Post    /    Dispatch %d of 8" % (g.stop + 1)
	if g.stop == g.Stop.CLERK and g.pair and g.stamps_enabled:
		hint = "Stamp a stuck partner's crate to release them."
	elif g.stop == g.Stop.REVERSE:
		hint = "Strip the King's signature and send Fig's three boards to the lift."
	elif g.stop == g.Stop.FLIGHT:
		hint = "Match your number to the gap. Missed gates come around again."
	elif g.stop in [g.Stop.SCHOOL, g.Stop.LIFT] and g.pair:
		hint = "Both riders must reach the exit."
	if g.stop != g.Stop.HOME:
		_word(480, 523, g.note if g.note_time > 0 else hint, 16, MINT)
	if not g.stopped:
		return
	_box(155, 147, 650, 223, INK)
	if SeatInput.reassign_mode:
		_word(480, 210, "CONTROLLER LOST", 25, GOLD)
		_word(480, 266, "Press A on a new pad or Enter for keyboard")
		return
	var home: bool = g.stop == g.Stop.HOME
	_word(480, 201, "FIG SIGNED FOR HER BENCH" if home else "LAST POST PAUSED", 25, GOLD)
	_word(
		480,
		241,
		"%05.2f s     /     %d springs     /     %d returns" % [g.clock, g.launches, g.returns],
		19
	)
	_word(
		480,
		278,
		(
			"%d partner launches     /     %d rescues" % [g.assists, g.rescues]
			if g.pair
			else "Try the stairs or return a delivery to the clerk."
		),
		16,
		MINT
	)
