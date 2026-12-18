extends Node2D

const Art := preload("res://scripts/modes/kart_art.gd")
const SKY := preload("res://assets/bg/jungle.png")
const BANANA := preload("res://assets/arcade/crown_banana.png")
const INK := Color("151629")
const GOLD := Color("ffda49")
const PAPER := Color("fff5d8")
const MINT := Color("72ffda")
const RED := Color("eb423d")
const WOOD := Color("a05036")
const STOPS := ["CRASH SITE", "CANOPY", "SORTING", "SILVERBACK", "LIFT GATE", "DELIVERED"]
@onready var game = get_parent()


func _process(_dt: float) -> void:
	queue_redraw()


func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _word(x: float, y: float, text: String, px := 17, color := PAPER) -> void:
	draw_string(
		ThemeDB.fallback_font,
		Vector2(x - 480, y),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		960,
		px,
		color
	)


func _draw() -> void:
	var shift := fmod(float(game.metres) * 0.45, 960.0)
	for x in [-shift, 960 - shift]:
		draw_texture_rect(SKY, Rect2(x, 0, 961, 540), false, Color("cfd7bf"))
	_box(0, 0, 960, 540, Color("22273644"))
	_box(0, 407, 960, 78, INK)
	_box(0, 413, 960, 63, Color("ae6e52"))
	_box(0, 433, 960, 39, Color("78443d"))
	for i in 14:
		_box(i * 82 - fmod(game.metres * 12, 82), 455, 53, 6, GOLD)
	if game.stage == game.Stage.CANOPY:
		_belt()
	_truck()
	_hazards()
	for rider in game.riders:
		_rider(rider)
	_hud()


func _belt() -> void:
	var color := MINT if game.canopy else GOLD
	for x in [249, 413, 576]:
		_box(x, 281, 11, 127, INK)
		_box(x + 3, 287, 4, 115, WOOD)
	for i in 10:
		var x := 240 + i * 35
		if game.canopy:
			_box(x, 282, 37, 18, INK)
		_box(x, 283, 32 if game.canopy else 11, 5, color)
	_box(294, 167, 220, 34, INK)
	_word(404, 190, "CANOPY   /   " + ("OPEN" if game.canopy else "NO POWER"), 16, color)
	if game.canopy:
		for i in 8:
			_word(260 + i * 40 + fmod(game.clock * 80, 40), 273, ">", 23, MINT)


func _wheel(x: float, y: float, r: float) -> void:
	var center := Vector2(x, y)
	draw_circle(center, r, INK)
	draw_circle(center, r * 0.74, Color("73849c"))
	for i in 5:
		var end := center + Vector2.from_angle(i * TAU / 5 + game.metres * 0.6) * r * 0.67
		draw_line(center, end, INK, r * 0.18)
	draw_circle(center, r * 0.32, GOLD)


func _head(pos: Vector2, id: int, scale_by: float) -> void:
	draw_set_transform(pos, 0, Vector2.ONE * scale_by)
	Art.pilot(self, id, true)
	draw_set_transform(Vector2.ZERO, 0)


func _crate(x: float, y: float) -> void:
	_box(x - 52, y - 49, 104, 98, INK)
	_box(x - 47, y - 44, 94, 88, WOOD)
	for d in [-1, 1]:
		draw_line(Vector2(x - 40 * d, y - 37), Vector2(x + 40 * d, y + 37), Color("e69047"), 10)
	_box(x - 24, y - 16, 48, 32, PAPER)
	_word(x, y + 8, "336", 20, INK)


func _truck() -> void:
	var x := (
		620.0 + 105 * sin(minf(game.age * 1.4, PI)) if game.stage == game.Stage.HEIST else 620.0
	)
	var y := 321.0 + sin(game.metres * 0.7) * 2
	if game.stage == game.Stage.LIFT:
		_box(496, 432 - game.gate, 134, 16, INK)
		_box(496, 432 - game.gate, 134, 6, GOLD)
		draw_line(Vector2(620, y), Vector2(513, 435 - game.gate), INK, 5)
	_box(x, y, 350, 76, INK)
	_box(x + 7, y + 8, 337, 41, RED)
	for i in 9:
		_box(x + 13 + i * 37, y + 35, 19, 7, PAPER)
	_box(x + 193, y - 126, 123, 133, INK)
	_box(x + 199, y - 120, 110, 126, GOLD)
	_box(x + 207, y - 109, 94, 79, Color("276078"))
	_head(Vector2(x + 254, y - 65), 2, 0.68)
	_box(x + 275, y - 46, 70, 74, INK)
	_box(x + 281, y - 40, 64, 61, GOLD)
	_box(x + 313, y - 29, 25, 17, PAPER)
	_wheel(x + 51, 398, 42)
	_wheel(x + 259, 398, 42)
	if game.stage == game.Stage.HOME:
		_crate(x + 135, y - 52)
		_box(x + 83, y - 108, 104, 18, INK)
		_head(Vector2(x + 135, y - 145), 3, 0.86)
		for i in 3:
			var v := Vector2.from_angle(-PI * 0.5 + (i - 1) * 0.6)
			var start := Vector2(x + 135, y - 160) + v * 42
			draw_line(start, start + v * 16, GOLD, 5)
		return
	var knock: bool = game.stage == game.Stage.LIFT and game.knocks > 0
	var kick := maxf(0, 1 - game.knock_time / 0.19) if knock else 0.0
	_crate(x + 135, y - 52 - 12 * kick)
	if game.stage == game.Stage.LIFT:
		if knock:
			_box(x + 42, y - 202, 186, 36, INK)
			_word(x + 135, y - 177, "KNOCK   ".repeat(game.knocks).strip_edges(), 19, GOLD)
			for i in game.knocks:
				var p := Vector2(x + 124 + i * 34, y - 144)
				draw_circle(p, 8 + kick * 5, PAPER)
		return
	if game.stage == game.Stage.SORTING:
		_clerk(Vector2(x + 120, y - 143))
	var ring := Vector2(x + 55, y - 64)
	if game.stage == game.Stage.HEIST:
		ring.y = lerpf(122, y - 64, minf(game.age / 1.6, 1))
		if game.age < 2.5:
			var claw := ring - Vector2(0, 24 + maxf(0, game.age - 1.6) * 245)
			draw_line(Vector2(ring.x, 55), claw, INK, 9)
			draw_line(Vector2(ring.x, 55), claw, GOLD, 4)
			for side in [-1, 1]:
				var knuckle := claw + Vector2(side * 38, 11)
				draw_line(claw, knuckle, INK, 12)
				draw_line(knuckle, knuckle + Vector2(-side * 4, 30), INK, 9)
	if game.window > 0:
		ring = Vector2(542, 376)
	draw_circle(ring, 36, INK)
	draw_arc(ring, 25, 0, TAU, 36, RED, 12)
	draw_arc(ring, 25, 3.75, 5.8, 18, PAPER, 4)
	if game.stage == game.Stage.SILVERBACK:
		var body := Vector2(x + 130, y - 112)
		Art.disc(self, body, 52, Color("45516d"))
		for side in [-1, 1]:
			var hand := body + Vector2(44 * side, 18)
			if side < 0 and game.fruit >= 0:
				hand += Vector2(-40, -8)
			draw_line(body, hand, INK, 36)
			draw_line(body, hand, Color("53658c"), 28)
			Art.disc(self, hand, 16, Color("ffc37c"))
		draw_set_transform(Vector2(x + 130, y - 145), 0)
		Art.pilot(self, 4, true, false)
		# The Silverback wears a swept silver crest. Lou keeps his hard hat.
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(-34, -33),
					Vector2(-18, -63),
					Vector2(-9, -52),
					Vector2(13, -71),
					Vector2(34, -32)
				]
			),
			Color("d6e3ef")
		)
		draw_set_transform(Vector2.ZERO, 0)
		_box(590, 70, 285, 17, INK)
		_box(594, 74, 277 * game.boss_hp / 36.0, 9, RED)


func _clerk(p: Vector2) -> void:
	# A low visor, round spectacles and a square stamp above the truck bed.
	Art.disc(self, p + Vector2(0, 41), 34, Color("197c79"))
	draw_set_transform(p, 0, Vector2.ONE * 0.75)
	Art.pilot(self, 5, true, false)
	draw_set_transform(p, 0)
	_box(-43, -42, 82, 18, INK)
	_box(-59, -32, 91, 7, MINT)
	for side in [-1, 1]:
		draw_arc(Vector2(side * 12, -2), 11, 0, TAU, 20, INK, 4)
	var hand := Vector2(-77, 17 if game.stamp < 0 else -31)
	draw_line(Vector2(-26, 22), hand, INK, 16)
	Art.disc(self, hand, 13, GOLD)
	draw_line(hand, hand + Vector2(0, 18), INK, 10)
	draw_rect(Rect2(hand.x - 23, hand.y + 15, 46, 16), INK)
	draw_rect(Rect2(hand.x - 19, hand.y + 24, 38, 5), RED)
	draw_set_transform(Vector2.ZERO, 0)


func _orange(p: Vector2) -> void:
	Art.disc(self, p, 21, Color("ff802b"))
	draw_circle(p - Vector2(6, 6), 5, GOLD)
	draw_line(p - Vector2(3, 20), p - Vector2(13, 29), MINT, 6)


func _hazards() -> void:
	if game.windup > 0:
		var t: float = 1 - game.windup / game.WINDUP
		var p := Vector2(701 - t * 51, lerpf(300, 413, t) - 340 * t * (1 - t))
		_box(610, 427, 81, 8, INK)
		_box(610, 427, 81 * t, 8, GOLD)
		_box(587, 130, 95, 34, INK)
		_word(635, 154, "ROLL!", 19, GOLD)
		_orange(p)
	if game.hazard >= 0:
		_orange(Vector2(game.hazard, 413))
	if game.fruit >= 0:
		var dest := Rect2(game.fruit - 28, 348, 56, 56)
		if game.returning >= 0:
			draw_circle(dest.get_center(), 33, MINT)
		draw_texture_rect(BANANA, dest, false)
	if game.stamp >= 0:
		var x: float = game.stamp
		_box(x - 69, 428, 138, 11, RED)
		for i in 7:
			_box(x - 67 + i * 20, 429, 8, 8, PAPER)
		_box(x - 56, 75, 112, 31, INK)
		_word(x, 97, "DROP %.1f" % game.drop, 16, GOLD)
		_crate(x, 163 + 220 * pow(clampf(1 - game.drop / 0.5, 0, 1), 2))


func _rider(r) -> void:
	var x: float = 657 + 68 * r.seat if r.boarded else r.x
	var y: float = 316 if r.boarded else 432 - r.height
	# Keep the wheels centred on the collision point, even in a wheelie.
	var tag := y - 146
	if r.seat == 1 and not r.boarded and absf(game.riders[0].x - r.x) < 72:
		tag -= 33
	var paint: Color = Art.COLORS[r.seat]
	if r.recovery > 0:
		paint = PAPER
	if r.dash > 0.83:
		draw_line(Vector2(x - 94, y - 22), Vector2(x, y - 22), GOLD, 9)
	_box(x - 24, y - 65, 42, 45, INK)
	_box(x - 20, y - 60, 34, 35, paint)
	_head(Vector2(x + 4, y - 81), r.seat, 0.67)
	_box(x + 9, y - 51, 42, 15, INK)
	_box(x + 13, y - 47, 34, 7, paint)
	if r.reload > 0.26 and not r.boarded:
		draw_line(Vector2(x + 52, y - 44), Vector2(x + 115, y - 44), GOLD, 4)
	_wheel(x - 15, y - 26, 27)
	_wheel(x + 29, y - (33 if r.dash > 0.83 else 12), 13)
	if r.boarded:
		return
	_box(x - 21, tag, 42, 25, INK)
	_word(x, tag + 18, "P%d" % (r.seat + 1), 15, paint.lightened(0.4))
	_box(x - 21, tag + 24, 42 * r.fuel, 4, MINT)


func _hint() -> String:
	if game.stage == game.Stage.HOME:
		return "Dot   /   I knew someone would knock back."
	if game.notice_time > 0:
		return game.notice
	var hint := "Dot is free!"
	match game.stage:
		game.Stage.HEIST:
			hint = "Catch the red ring! Roll right. Jump the oranges."
		game.Stage.CANOPY:
			if game.canopy:
				hint = "Jump onto the belt for a faster crossing."
			else:
				hint = "Fire at a banana to power the belt, or roll below."
		game.Stage.SORTING:
			hint = "Move off the stripes before the crate drops!"
		game.Stage.SILVERBACK:
			if game.window > 0:
				hint = "Wheelie into the ring!   %.1f" % game.window
			else:
				hint = "Return a banana to expose the ring or keep firing."
		game.Stage.LIFT:
			if game.knocks == 2:
				hint = "Two knocks! Tap fire once to answer Dot."
			elif game.knocks == 1:
				hint = "Listen to crate 336..."
			else:
				hint = "Roll right onto the lift. It lowers for both riders."
	return hint


func _hud() -> void:
	_box(0, 0, 960, 58, INK)
	_word(101, 35, STOPS[game.stage], 19, GOLD)
	_word(493, 35, _hint(), 18)
	_word(886, 36, "%05.2f s" % game.clock, 20, MINT)
	if game.stage < game.Stage.SILVERBACK:
		_box(0, 54, 960 * game.progress / game.LENGTH[game.stage], 4, GOLD)
	_box(0, 479, 960, 61, INK)
	var key := "P1   A / D   Roll      Space   Hover      Right arrow   Fire      Shift   Wheelie"
	if GameData.using_gamepad:
		key = "Stick   Roll      A   Hover      RT   Fire      LB   Wheelie      Start   Pause"
	_word(480, 501, key, 16)
	var help := "Esc   Pause"
	if game.pair:
		help = "P2   J / L   Roll      I   Hover      U   Fire      O   Wheelie      Esc   Pause"
	_word(480, 525, help, 15, MINT)
	if game.stopped:
		var home: bool = game.stage == game.Stage.HOME
		_box(156, 154, 464 if home else 648, 228, INK)
		if SeatInput.reassign_mode:
			_box(156, 154, 648, 228, INK)
			_word(480, 232, "Controller lost", 25, GOLD)
			_word(480, 275, "A on a pad or Enter for keyboard", 19)
			return
		var title := "CHASE PAUSED"
		if game.stage == game.Stage.HOME:
			title = "DOT IS FREE   /   " + ("RING STOLEN" if game.stole else "RING RECOVERED")
		_word(388 if home else 480, 213, title, 22, GOLD)
		_word(
			388 if home else 480,
			264,
			(
				"%05.2f s   /   %.1f s on the belt   /   %d spills"
				% [game.clock, game.shortcut, game.spills]
			),
			17
		)
