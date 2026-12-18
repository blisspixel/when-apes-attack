extends Node2D

## The royal freight road. The rider's contact patch is the zero plane.
## Every road stripe, rail, gate and shadow uses the same perspective.

const Art := preload("res://scripts/modes/kart_art.gd")
const INK := Color("090f29")
const BLUE := Color("1a2b53")
const SEA := Color("29eddd")
const GOLD := Color("ffd44d")
const HOT := Color("ff5156")
const SEED := Color("e97739")
const WHITE := Color("fff5d9")
const SKY := Color("74ffff")
const HALF := 365.0
const FAR := 230.0
const CONTACT := 435.0
const STEP := 5.0

var field: Node
var seat := 0
var race
var _split := false
var _distance := 0.0
var _time := 0.0
var _side := 0.0
var _lean := 0.0
var _speed := 0.0
var _turn := 0.0
var _boost := false
var _finish_type := FontVariation.new()


func _ready() -> void:
	_finish_type.base_font = ThemeDB.fallback_font
	_finish_type.variation_embolden = 1.1


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	race = field.racers[seat] if field else get_parent()
	_split = field != null and field.drivers.size() == 2
	_distance = race.distance
	_time = race.clock
	_side = race.rider_x
	_lean = race.lean
	_speed = race.speed / 60.0
	_boost = race.boost > 0
	_turn = field.course.bend(_distance) if field else sin(_distance * 0.012 + 0.62)
	_sky()
	_track()
	if field:
		_pack()
		if not _split:
			_speed_lines()
	else:
		_obstacles()
		_speed_lines()
		if race.ghost:
			_ghost(race.ghost.sample())
		_rider()


# Project a cross section into screen space. x/y are the road centre,
# z is the perspective multiplier. Bends flatten near the contact patch.
func _section(ahead: float) -> Vector3:
	var scale_z := 33.0 / (33.0 + ahead)
	var falloff := 1.0 - scale_z
	var bend := 210 * sin(_distance * 0.012 + 0.62 + ahead * 0.011)
	bend += 78 * cos(_distance * 0.021 + ahead * 0.028)
	if field:
		bend = 202 * field.course.bend(_distance + ahead * 0.83)
	var x := 480 - _side * (134 if field else 81) * scale_z + falloff * bend
	var y := CONTACT - falloff * (312 + 17 * sin((_distance + ahead * 0.21) * 0.016))
	if _split:
		y = 238 - falloff * (169 + 9 * sin((_distance + ahead * 0.21) * 0.016))
	return Vector3(x, y, scale_z)


func _at(section: Vector3, lane: float, up := 0.0) -> Vector2:
	return Vector2(section.x + lane * HALF * section.z, section.y - up * section.z)


func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	Art.oval(self, center, Vector2(rx, ry), color)


func _path(points: Array, color: Color, width: float) -> void:
	draw_polyline(PackedVector2Array(points), color, width, true)


func _sky() -> void:
	var night: bool = field != null and field.route == 2
	var horizon := 94.0 if _split else 180.0
	var district := _district(_distance + 185)
	var sky := Color("55387f") if night else Color("50cfea")
	var low := Color("ff7956") if night else Color("fff2ab")
	for i in 16:
		draw_rect(Rect2(0, i * horizon / 16, 960, horizon / 16 + 1), sky.lerp(low, i / 16.0))
	var sun := Vector2(710 - _turn * 30, horizon * 0.54)
	Art.dot(self, sun, 50, Color(low, 0.5))
	Art.dot(self, sun, 38, WHITE)
	for i in 5:
		var base := Vector2(
			fposmod(i * 254 - _turn * 51 - _distance * 0.04, 1280) - 100,
			horizon * (0.31 + fposmod(i * 0.43, 0.35))
		)
		for j in 4:
			_ellipse(base + Vector2(24 * j, -11 if j == 1 else 0), 30, 14, Color(WHITE, 0.6))
	for i in range(-2, 14):
		var base := Vector2(93 * i - _turn * 87, horizon)
		var peak := (
			base + Vector2(6, -(34 + int(absf(sin(i * 7)) * 56)) * (0.56 if _split else 1.0))
		)
		var shade := Color("444277") if night else Color("499aa3")
		draw_colored_polygon(
			PackedVector2Array([base + Vector2(-98, 0), peak, base + Vector2(98, 0)]), shade
		)
		draw_colored_polygon(
			PackedVector2Array([peak, base + Vector2(98, 0), base + Vector2(40, 0)]),
			shade.lightened(0.23)
		)
	if district == 2:
		for i in range(-3, 23):
			var h := (48 + absi(i * 73) % 76) * (0.54 if _split else 1.0)
			var x := i * 56 - _turn * 100
			draw_rect(Rect2(x, horizon - h, 50, h), BLUE)
			draw_rect(Rect2(x + 36, horizon - h, 14, h), Color("51658c"))
			for j in 4:
				draw_rect(Rect2(x + 5, horizon - h + 6 + j * 10, 23, 4), GOLD if night else SEA)
		# The tooth-shaped tower is the last landmark before Fig's tram stop.
		var tower := Vector2(610 - _turn * 90, horizon)
		draw_set_transform(tower, 0, Vector2.ONE * (0.55 if _split else 1.0))
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(-28, 0),
					Vector2(-44, -147),
					Vector2(-27, -153),
					Vector2(0, -132),
					Vector2(27, -153),
					Vector2(44, -147),
					Vector2(28, 0)
				]
			),
			WHITE
		)
		for j in 6:
			draw_rect(Rect2(-23, -118 + j * 16, 46, 9), BLUE)
		draw_set_transform(Vector2.ZERO, 0)
	for i in range(-4, 23):
		var base := Vector2(i * 57 - _turn * 115, horizon + 10)
		var r := (34 + absf(sin(i * 8)) * 34) * (0.65 if _split else 1.0)
		var leaves := Color("143b56") if night else Color("128273")
		Art.dot(self, base, r + 6, leaves.lightened(0.32))
		Art.dot(self, base + Vector2(-4, 9), r + 5, leaves)
	draw_rect(Rect2(0, horizon - 4, 960, 540), Color("427644") if night else Color("91c744"))


func _district(metres: float) -> int:
	if field:
		return field.course.district(metres)
	return clampi(floori(metres / 600), 0, 2)


func _palm() -> void:
	var crown := Vector2(-48, -366)
	var trunk := [Vector2.ZERO, Vector2(22, -147), Vector2(5, -270), crown]
	_path(trunk, INK, 45)
	_path(trunk, Color("b74b2f"), 32)
	for j in 6:
		var root := Vector2(17, -37 - j * 42)
		_path([root + Vector2(-16, 4), root + Vector2(13, -2)], SEED, 10)
	for side in [-1, 1]:
		for i in 3:
			var elbow := crown + Vector2(side * (60 + i * 21), -125 + i * 68)
			var end := crown + Vector2(side * (161 + i * 15), -85 + i * 116)
			var shape := PackedVector2Array([crown, elbow, end, elbow + Vector2(-9 * side, 68)])
			draw_colored_polygon(shape, Color("088355") if i % 2 else Color("60bc34"))
			draw_polyline(PackedVector2Array([crown, elbow, end]), INK, 7, true)
			draw_line(crown, elbow + Vector2(0, 14), Color("beed46"), 6)
	for i in 3:
		Art.disc(self, crown + Vector2(29 * i - 27, 12 if i == 1 else 0), 21, SEED)


func _stall() -> void:
	draw_rect(Rect2(-104, -195, 208, 195), INK)
	draw_rect(Rect2(-92, -180, 184, 166), Color("8b423b"))
	draw_rect(Rect2(-109, -61, 218, 49), SEED)
	draw_rect(Rect2(-104, -55, 208, 11), GOLD)
	for i in 4:
		draw_arc(Vector2(-68 + i * 45, -91), 23, 0.22, 2.7, 12, GOLD, 13, true)
	for i in 6:
		var x := i * 44 - 132
		var fabric := WHITE if i % 2 else HOT
		draw_rect(Rect2(x, -222, 44, 54), fabric)
		Art.dot(self, Vector2(x + 22, -169), 22, fabric)
	_path([Vector2(-136, -223), Vector2(136, -223)], INK, 10)


func _stop() -> void:
	draw_rect(Rect2(-89, -218, 178, 170), INK)
	draw_rect(Rect2(-78, -206, 156, 145), Color("5282ae"))
	for x in [-68, 68]:
		draw_rect(Rect2(x - 6, -243, 12, 243), INK)
	draw_rect(Rect2(-125, -258, 250, 30), INK)
	draw_rect(Rect2(-120, -257, 240, 16), SEA)
	Art.bench(self)


# Turbo's old postal flag points to the opening before the yellow shoulder.
func _mailbox() -> void:
	draw_rect(Rect2(-10, -155, 20, 155), INK)
	draw_rect(Rect2(-84, -212, 168, 112), INK)
	draw_rect(Rect2(-76, -204, 152, 96), GOLD)
	_path([Vector2(-76, -193), Vector2(0, -141), Vector2(76, -193)], INK, 10)
	_path([Vector2(-73, -111), Vector2(-19, -154)], INK, 8)
	_path([Vector2(73, -111), Vector2(19, -154)], INK, 8)
	draw_rect(Rect2(58, -301, 12, 146), INK)
	draw_rect(Rect2(68, -301, 86, 54), INK)
	draw_rect(Rect2(70, -293, 76, 38), HOT)


func _flag() -> void:
	draw_rect(Rect2(-7, -210, 14, 210), INK)
	draw_rect(Rect2(-4, -207, 7, 204), WHITE)
	draw_colored_polygon(
		PackedVector2Array([Vector2(0, -218), Vector2(140, -187), Vector2(0, -117)]), HOT
	)
	draw_arc(Vector2(41, -184), 24, 0.18, PI, 12, GOLD, 12, true)


func _ribbon(a: Vector3, b: Vector3, left: float, right: float, color: Color) -> void:
	draw_primitive(
		PackedVector2Array([_at(a, left), _at(a, right), _at(b, right), _at(b, left)]),
		PackedColorArray([color]),
		PackedVector2Array()
	)


func _track() -> void:
	var stripe := floori(_distance / STEP)
	var offset := fposmod(_distance, STEP)
	var far_edge := _section(FAR + STEP - offset)
	var horizon := Vector3(far_edge.x + 24 * _turn, far_edge.y - 5, 0.01)
	_ribbon(horizon, far_edge, -1.2, 1.2, BLUE)
	var dark: bool = field != null and field.route == 2
	for i in range(int(FAR / STEP), -4, -1):
		var near_edge := _section(i * STEP - offset)
		var n := i + stripe
		var alt := posmod(n, 2) == 0
		var grass := Color("92c447") if posmod(n, 6) < 3 else Color("a5d344")
		_ribbon(far_edge, near_edge, -28, 28, grass.darkened(0.48) if dark else grass)
		_ribbon(far_edge, near_edge, -1.32, 1.32, Color("ad6034") if dark else Color("de8f44"))
		var cut: int = field.course.side_road(n * STEP) if field else 0
		if cut:
			_ribbon(far_edge, near_edge, cut, cut * 1.62, INK)
			_ribbon(far_edge, near_edge, cut, cut * 1.56, GOLD if alt else Color("ed9d29"))
		_ribbon(far_edge, near_edge, -1.12, 1.12, INK)
		_ribbon(far_edge, near_edge, -1, 1, Color("575467") if alt else Color("5d596d"))
		for side in [-1, 1]:
			if side != cut:
				_ribbon(far_edge, near_edge, side, side * 1.1, HOT if alt else WHITE)
			_ribbon(far_edge, near_edge, side * 0.94, side * 0.96, WHITE)
			if posmod(n, 3) == 0:
				_ribbon(far_edge, near_edge, 0.315 * side, 0.34 * side, Color("ece7c4"))
		far_edge = near_edge
	for i in range(int(FAR / STEP), -2, -1):
		var n := i + stripe
		if posmod(n, 5) != 0:
			continue
		var line := _section(i * STEP - offset)
		for side in [-1, 1]:
			var base := _at(line, side * 1.96)
			# The longest outstretched hand or palm frond fits inside this radius.
			if base.x < -250 * line.z or base.x > 960 + 250 * line.z:
				continue
			var scale_y := line.z * (0.76 if _split else 1.0)
			draw_set_transform(base, 0, Vector2(side * line.z, scale_y))
			_ellipse(Vector2.ZERO, 142, 23, Color("12263877"))
			var variation := posmod(n + (5 if side < 0 else 0), 20)
			if field and field.course.mailbox(n * STEP) == side:
				_mailbox()
			elif variation == 0 or variation == 10:
				match _district(n * STEP):
					0:
						_palm()
					1:
						_stall()
					2:
						if variation == 0:
							_stop()
						else:
							_palm()
			elif variation == 5:
				_flag()
			else:
				var fan := 2 + posmod(int(n / 5.0) + side, 3)
				draw_set_transform(
					base + Vector2(0, -125 * scale_y), 0, Vector2.ONE * scale_y * 1.4
				)
				Art.disc(self, Vector2(0, 49), 35, Art.COLORS[fan])
				for hand in [-1, 1]:
					var foot := Vector2(hand * 23, 78)
					Art.disc(self, foot, 14, Art.INK)
					var fist := Vector2(hand * 61, 3 + 15 * sin(_time * 7 + n))
					draw_line(Vector2(hand * 18, 40), fist, INK, 20)
					draw_line(Vector2(hand * 18, 40), fist, Art.FUR[fan], 13)
					Art.disc(self, fist, 11, Art.FUR[fan])
				Art.pilot(self, fan, true)
	draw_set_transform(Vector2.ZERO, 0)


func _pack() -> void:
	var objects := []
	for gate in field.course.gates:
		if gate.z >= _distance and gate.z <= _distance + FAR:
			objects.append(gate)
	for kart in field.racers:
		if kart == race or kart.finish_time:
			continue
		if kart.distance >= _distance - 4 and kart.distance < _distance + FAR:
			objects.append({"z": kart.distance, "kind": "kart", "x": kart.rider_x, "driver": kart})
	objects.sort_custom(func(a, b): return a.z > b.z)
	for obj in objects:
		var z: float = obj.z - _distance
		var line := _section(z)
		var size := line.z * (0.66 if _split else 1.0)
		var base := _at(line, obj.x)
		match obj.kind:
			"ramp":
				_ramp(z, obj.x, obj.has("launch"))
			"kart":
				_kart(obj.driver, base, size)
			"finish":
				draw_set_transform(base, 0, Vector2(line.z, size))
				_finish()
			"crate":
				if obj.has("wall"):
					if obj.x == 0:
						_wall(line, z)
				elif z < 42 and absf(_side - obj.x) < 0.30:
					_ribbon(line, _section(-6), obj.x - 0.26, obj.x + 0.26, Color(HOT, 0.48))
				draw_set_transform(base, 0, Vector2.ONE * size)
				_crate()
			"parcel":
				_ellipse(base, 68 * size, 12 * size, Color("070a2555"))
				draw_set_transform(
					base + Vector2(0, -65 * size), sin(_time * 4) * 0.12, Vector2.ONE * size
				)
				_parcel()
		draw_set_transform(Vector2.ZERO, 0)
	# A drafting kart can pass the camera before it passes the driver.
	# Keep this seat visible even if the bump starts directly behind it.
	_kart(race, _at(_section(0), _side), 0.66 if _split else 1.0)


func _parcel() -> void:
	draw_rect(Rect2(-58, -54, 116, 108), INK)
	draw_rect(Rect2(-50, -46, 100, 92), GOLD)
	draw_rect(Rect2(-50, 23, 100, 23), SEED)
	draw_rect(Rect2(-10, -46, 20, 92), WHITE)
	_path([Vector2(-47, -42), Vector2(0, -5), Vector2(47, -42)], INK, 8)
	Art.dot(self, Vector2(0, 5), 22, HOT)
	draw_arc(Vector2(0, 1), 12, 0.1, 2.95, 12, GOLD, 7, true)


func _kart(kart, base: Vector2, size: float) -> void:
	_ellipse(base, 83 * size, 17 * size, Color("0a072999"))
	var hop: float = -kart.lift * 103 + sin(kart.distance * 0.76) * 1.3
	var anchor := base + Vector2(0, hop * size)
	var angle: float = kart.lean * 0.10
	if kart.impact > 0:
		angle = sin(_time * 36) * 0.28
	var pose := Transform2D(angle, Vector2.ONE * size, 0, anchor)
	Art.kart(self, pose, kart.id, false, kart.boost > 0)
	if kart.shield > 0:
		draw_arc(anchor + Vector2(0, -74 * size), 102 * size, 0, TAU, 32, SEA, 4 * size, true)
	if kart.incoming > 0:
		var nut := anchor + Vector2(0, -65 - 165 * kart.incoming) * size
		Art.dot(self, nut, 23 * size, INK)
		Art.dot(self, nut, 18 * size, SEED)
	if kart.drift > 0:
		var sparks := SEA if kart.drift >= 1 else GOLD
		for side in [-1, 1]:
			for i in 5:
				var start := anchor + Vector2(side * 55, 0) * size
				var dir := Vector2(side * (12 + i * 4), 5 + i * 4)
				draw_line(start, start + dir * size * (1.0 + sin(_time * 41 + i)), sparks, 4 * size)
	if kart != race and kart.seat >= 0 and size > 0.28:
		var tag := base + Vector2(0, (hop - 175) * size)
		var copy := "P%d" % (kart.seat + 1)
		var width := 14 + copy.length() * 9
		draw_rect(Rect2(tag.x - width * 0.5, tag.y - 15, width, 20), INK)
		draw_string(
			_finish_type,
			tag - Vector2(width * 0.5, 0),
			copy,
			HORIZONTAL_ALIGNMENT_CENTER,
			width,
			13,
			WHITE
		)


func _obstacles() -> void:
	# The course is sorted in increasing distance. Paint far gates first.
	for i in range(race.gates.size() - 1, -1, -1):
		var gate: Dictionary = race.gates[i]
		var z: float = gate.z - _distance
		if z < 0 or z > FAR:
			continue
		var line := _section(z)
		if gate.kind == "ramp":
			_ramp(z, gate.x)
			continue
		# Keep the threat readable as the rider starts to obscure a nearby crate.
		if gate.kind == "crate" and z < 42 and absf(_side - gate.x) < 0.30:
			var warn := Color(HOT, (1.0 - z / 42.0) * 0.62)
			_ribbon(line, _section(-6), gate.x - 0.30, gate.x + 0.30, warn)
		draw_set_transform(_at(line, gate.x), 0, Vector2.ONE * line.z)
		match gate.kind:
			"ring":
				_ring()
			"crate":
				_crate()
			"finish":
				_finish()
		draw_set_transform(Vector2.ZERO, 0)


func _wall(line: Vector3, z: float) -> void:
	# Join the three crates so no apparent lane opens between them.
	var top := 40.0 if _split else 58.0
	for i in 18:
		var left := -1 + i / 9.0
		var a := _at(line, left, top)
		var b := _at(line, left + 1.0 / 9.0, top)
		draw_line(a, b, HOT if i % 2 else WHITE, maxf(3, line.z * top))
	if z < 42 and race.lift < 0.32:
		_ribbon(line, _section(-6), -1, 1, Color(HOT, 0.25))


func _ramp(z: float, x: float, launch := false) -> void:
	var paint := GOLD if launch else SEA
	if launch:
		for i in 4:
			var near := _section(z - 12 - i * 5)
			var far := _section(z - 10 - i * 5)
			for side in [-1, 1]:
				var edge: float = x + side * 0.24
				_ribbon(far, near, edge - 0.025, edge + 0.025, paint)
	var a := _section(z + 9)
	var b := _section(z - 6)
	_ribbon(a, b, x - 0.255, x + 0.255, INK)
	_ribbon(a, b, x - 0.23, x + 0.23, paint)
	_ribbon(a, b, x - 0.20, x + 0.20, Color("794527") if launch else Color("00758c"))
	for i in 3:
		var base := _section(z + i * 4 - 4)
		var tip := _section(z + i * 4 - 1)
		var light := WHITE if int(_time * 8) % 3 == i else paint
		_path(
			[_at(base, x - 0.163), _at(tip, x), _at(base, x + 0.163)], light, maxf(2.0, 12 * tip.z)
		)
	# The upstanding arrows stay legible even when the ramp is foreshortened.
	for i in 2:
		var p := _at(a, x, 30 + i * 33 + 7 * sin(_time * 7))
		var arm := Vector2(54, 28) * a.z
		var points := [p + Vector2(-arm.x, arm.y), p, p + arm]
		_path(points, INK, 21 * a.z)
		_path(points, paint, 13 * a.z)


func _ring() -> void:
	var center := Vector2(0, -82 - 5 * sin(_time * 6))
	_ellipse(Vector2.ZERO, 65, 12, Color("020520bb"))
	_ellipse(Vector2.ZERO, 40, 6, GOLD)
	Art.dot(self, center, 81, Color("ffcc4144"))
	draw_arc(center, 60, 0, TAU, 42, INK, 27, true)
	draw_arc(center, 60, 0, TAU, 42, SEED, 19, true)
	draw_arc(center, 63, 0, TAU, 42, GOLD, 13, true)
	draw_arc(center, 64, 3.75, 5.12, 18, WHITE, 8, true)
	draw_arc(center, 56, 0.34, 1.78, 15, WHITE, 5, true)
	for i in 4:
		var pos := center + Vector2.from_angle(i * PI / 2 + _time * 2.2) * 65
		Art.dot(self, pos, 6, WHITE)
	var star := center + Vector2.from_angle(_time * -2.75) * 71
	draw_line(star + Vector2(0, -15), star + Vector2(0, 15), WHITE, 5)
	draw_line(star + Vector2(-15, 0), star + Vector2(15, 0), WHITE, 5)


func _crate() -> void:
	_ellipse(Vector2(0, -3), 90, 20, Color("020520bb"))
	draw_rect(Rect2(-76, -99, 152, 99), INK)
	draw_rect(Rect2(-70, -92, 140, 85), HOT)
	draw_rect(Rect2(-62, -78, 124, 59), Color("af3155"))
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(-70, -94), Vector2(-58, -108), Vector2(58, -108), Vector2(70, -94)]
		),
		Color("ffb472")
	)
	for i in 4:
		var p := Vector2(-66 + 34 * i, -73)
		draw_colored_polygon(
			PackedVector2Array([p, p + Vector2(20, 0), p + Vector2(2, 50), p + Vector2(-18, 50)]),
			WHITE
		)
	draw_rect(Rect2(-78, -92, 16, 86), INK)
	draw_rect(Rect2(62, -92, 16, 86), INK)
	for x in [-70, 70]:
		for y in [-82, -16]:
			Art.dot(self, Vector2(x, y), 4, WHITE)
	Art.dot(self, Vector2(0, -51), 36, INK)
	Art.dot(self, Vector2(0, -51), 28, HOT)
	draw_rect(Rect2(-5, -71, 10, 24), WHITE)
	Art.dot(self, Vector2(0, -37), 5, WHITE)


func _finish() -> void:
	for side in [-1, 1]:
		var x: int = side * 381
		draw_rect(Rect2(x - 21, -275, 42, 275), INK)
		draw_rect(Rect2(x - 14, -255, 28, 255), GOLD)
		draw_rect(Rect2(x - 5, -246, 10, 246), HOT)
	draw_rect(Rect2(-407, -302, 814, 101), INK)
	for row in 2:
		for i in 40:
			var c := WHITE if (i + row) % 2 == 0 else INK
			draw_rect(Rect2(-400 + i * 20, -295 + row * 20, 20, 20), c)
			draw_rect(Rect2(-400 + i * 20, -249 + row * 20, 20, 20), c)
			draw_rect(Rect2(-400 + i * 20, -4 + row * 7, 20, 7), c)
	draw_rect(Rect2(-167, -307, 334, 111), INK)
	draw_rect(Rect2(-155, -295, 310, 87), GOLD)
	draw_string(
		_finish_type, Vector2(-155, -229), "FINISH", HORIZONTAL_ALIGNMENT_CENTER, 310, 64, INK
	)


func _speed_lines() -> void:
	if GameData.controls.reduced or _speed < 0.35:
		return
	for i in range(40 if _boost else 15):
		var side := 1 if i % 2 else -1
		var t := fposmod(i * 0.294 + _distance * 0.022, 1.0)
		var start := Vector2(480 + 218 * side, 170)
		var end := Vector2(480 + (510 + i * 6) * side, 95 + fposmod(i * 378.2, 510))
		var color := Color(SKY if _boost else WHITE, sin(t * PI) * _speed * 0.65)
		draw_line(start.lerp(end, t), start.lerp(end, t + 0.19), color, 1 + 3 * t)


func _ghost(point: Vector3) -> void:
	var ahead := point.x - _distance
	if point.x == 0 or ahead < -4 or ahead > FAR:
		return
	var section := _section(ahead)
	var origin := _at(section, point.y, point.z * 92)
	var tint := Color("92ffefba")
	draw_set_transform(origin, 0, Vector2.ONE * section.z)
	_ellipse(Vector2(0, -4), 83, 13, Color("92ffef4f"))
	for side in [-1, 1]:
		draw_arc(Vector2(52 * side, -30), 27, 0, TAU, 24, tint, 6)
		draw_line(Vector2(52 * side, -30), Vector2(0, -74), tint, 10)
	draw_rect(Rect2(-32, -75, 64, 43), tint, false, 7)
	draw_circle(Vector2(0, -107), 30, tint, false, 6)
	draw_set_transform(Vector2.ZERO, 0)


func _rider() -> void:
	var base := _at(_section(0), _side)
	var jump: float = race.lift
	var bump := sin(_distance * 0.92) * _speed * 1.6
	var shake := 0.0
	if race.impact > 0 and not GameData.controls.reduced:
		shake = 6 * sin(_time * 53) * GameData.shake_intensity
	_ellipse(base, 90 - jump * 18, 18 - 7 * jump, Color("02061ddd"))
	if _boost:
		_ellipse(base, 92, 13, Color("07f4fa88"))
	var origin := base + Vector2(shake, -92 * jump - 3 + bump)
	draw_set_transform(origin, _lean * 0.06)
	# Steel axle, cross braces, and the blue bucket seat.
	draw_rect(Rect2(-57, -31, 114, 14), INK)
	draw_rect(Rect2(-55, -27, 110, 5), Color("8bbddb"))
	for side in [-1, 1]:
		var bottom := Vector2(side * 43, -17)
		var top := Vector2(-side * 33, -66)
		draw_line(bottom, top, INK, 12)
		draw_line(bottom, top, SKY, 4)
	draw_rect(Rect2(-50, -73, 100, 27), INK)
	draw_rect(Rect2(-42, -68, 84, 13), Color("355ef4"))
	_pilot(origin, jump)
	draw_set_transform(origin, _lean * 0.06)
	_path([Vector2(-41, -79), Vector2(-34, -49), Vector2(34, -49), Vector2(41, -79)], INK, 11)
	draw_rect(Rect2(-35, -80, 70, 35), INK)
	draw_rect(Rect2(-31, -75, 62, 26), Color("354ccd"))
	draw_rect(Rect2(-31, -75, 62, 5), Color("53a6ff"))
	draw_rect(Rect2(-16, -63, 32, 8), HOT if not _boost else SEA)
	for side in [-1, 1]:
		var hub := Vector2(side * 54, -33).rotated(_lean * 0.06)
		draw_set_transform(origin + hub, side * 0.12 + _lean * 0.06)
		_wheel(side)
		var jet := Vector2(side * 24, -32).rotated(_lean * 0.06)
		draw_set_transform(origin + jet, _lean * 0.14)
		_exhaust(side, jump)
	draw_set_transform(Vector2.ZERO, 0)
	if race.impact > 0:
		for i in 12:
			var direction := Vector2.from_angle(i * TAU / 12 + _time)
			draw_line(origin + direction * 58, origin + direction * 89, HOT, 4)


func _pilot(origin: Vector2, jump: float) -> void:
	var skin := Color("ffad6e")
	var hip := origin + Vector2(_lean * 5, -60)
	var tilt := _lean * 0.23
	draw_set_transform(hip, tilt)
	for side in [-1, 1]:
		var wrist := Vector2(side * 53, 1)
		var arm := [Vector2(side * 27, -37), Vector2(side * 49, -21), wrist]
		_path(arm, INK, 23)
		_path(arm, skin, 13)
		Art.dot(self, wrist, 11, INK)
		Art.dot(self, wrist, 7, Color("336699"))
	var shirt := PackedVector2Array(
		[
			Vector2(-26, 0),
			Vector2(-32, -16),
			Vector2(-43, -15),
			Vector2(-50, -34),
			Vector2(-30, -53),
			Vector2(0, -57),
			Vector2(30, -53),
			Vector2(50, -34),
			Vector2(43, -15),
			Vector2(32, -16),
			Vector2(26, 0)
		]
	)
	draw_colored_polygon(shirt, Color("dc263e"))
	draw_polyline(shirt, INK, 5, true)
	_path([Vector2(-47, -34), Vector2(-29, -50), Vector2(-15, -51)], Color("ff976b"), 4)
	_path([Vector2(47, -34), Vector2(29, -50), Vector2(15, -51)], HOT, 5)
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(-2, -45),
				Vector2(13, -45),
				Vector2(3, -34),
				Vector2(12, -34),
				Vector2(-9, -19),
				Vector2(-3, -31),
				Vector2(-14, -31)
			]
		),
		GOLD
	)
	var head := hip + Vector2(2 * _lean, -75 + jump * 4).rotated(tilt)
	draw_set_transform(head, tilt * 0.7)
	for side in [-1, 1]:
		var ear := Vector2(side * 24, 3)
		Art.dot(self, ear, 10, INK)
		Art.dot(self, ear, 6, skin)
	Art.dot(self, Vector2.ZERO, 29, INK)
	Art.dot(self, Vector2.ZERO, 25, skin)
	var hair := PackedVector2Array(
		[
			Vector2(-25, 9),
			Vector2(-31, -19),
			Vector2(-20, -16),
			Vector2(-22, -34),
			Vector2(-4, -30),
			Vector2(11, -39),
			Vector2(10, -29),
			Vector2(31, -26),
			Vector2(25, -16),
			Vector2(32, -11),
			Vector2(24, 11),
			Vector2(15, 9),
			Vector2(10, 20),
			Vector2(-6, 14),
			Vector2(-17, 20),
			Vector2(-18, 9)
		]
	)
	draw_colored_polygon(hair, Color("662b35"))
	draw_polyline(hair + PackedVector2Array([hair[0]]), INK, 5, true)
	_path([Vector2(-19, -30), Vector2(-4, -26), Vector2(8, -33)], Color("ed8158"), 4)
	_path([Vector2(-27, -13), Vector2(-22, -1), Vector2(-20, -6)], Color("ac5040"), 4)
	_path([Vector2(10, -26), Vector2(26, -24), Vector2(22, -18)], Color("b94b34"), 5)


func _wheel(side: int) -> void:
	var axis := PackedVector2Array([Vector2(0, -23), Vector2(0, 21)])
	draw_polyline(axis, INK, 29)
	for p in axis:
		Art.dot(self, p, 15, INK)
		Art.dot(self, p, 9, Color("39406a"))
	draw_rect(Rect2(-10, -26, 20, 50), Color("353858"))
	draw_line(Vector2(side * 11, -23), Vector2(side * 11, 22), SEA, 3)
	for i in 6:
		var y := -23 + fposmod(_distance * 8 + i * 8, 48)
		_path([Vector2(-9, y), Vector2(0, y + 3), Vector2(9, y)], INK, 4)


func _exhaust(side: int, jump: float) -> void:
	var length := 13 + 22 * _speed + 21 * jump + 6 * sin(_time * 43 + side)
	if _boost:
		length += 62
	var tip := Vector2(-_lean * length * 0.21, 14 + length)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-15, 0), Vector2(15, 0), tip]), SEA if _boost else HOT
	)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), tip * 0.72]), WHITE if _boost else GOLD
	)
	for i in 4:
		var age := fposmod(_distance * 0.057 + i * 0.25, 1.0)
		var mote := tip * (0.65 + age) + Vector2(17 * sin(i * 25 + _time), 0)
		Art.dot(self, mote, 3 * (1 - age), SKY if _boost else GOLD)
	draw_rect(Rect2(-14, -21, 28, 22), INK)
	draw_rect(Rect2(-9, -19, 18, 16), Color("4087c1"))
	Art.dot(self, Vector2.ZERO, 17, INK)
	Art.dot(self, Vector2.ZERO, 13, Color("597197"))
	Art.dot(self, Vector2.ZERO, 10, SEA if _boost else SEED)
	Art.dot(self, Vector2.ZERO, 6, WHITE)
