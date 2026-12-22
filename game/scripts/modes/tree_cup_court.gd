extends Node2D

## A moonlit version of the striped court, pyramid and last tree from the
## original orbital arena. The seed and scoreboard render above both riders.

const GOLD := Color("ffd34a")
const ICE := Color("5aeaff")
const LEAF := Color("bdff61")
const WHITE := Color("fff7db")
const NIGHT := Color("0b0d26")
const RIM := Color("463572")
const MOSS := Color("106a69")
const JADE := Color("399a7b")
const PINK := Color("ff7588")
const SEED := Color("fe994a")
const MID := 480.0

var _overlay := Node2D.new()
var _bold := FontVariation.new()
var _now := 0.0
@onready var cup = get_parent()


func _ready() -> void:
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.7
	_overlay.z_index = 100
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)


func _process(_delta: float) -> void:
	_now = cup.clock
	queue_redraw()
	_overlay.queue_redraw()


func _label(x: float, y: float, message: String, size: int, color: Color) -> void:
	var pos := Vector2(x - MID, y)
	_overlay.draw_string(_bold, pos, message, HORIZONTAL_ALIGNMENT_CENTER, 960, size, color)


func _draw() -> void:
	_orbit()
	_pyramid()
	_last_tree()
	_pitch()
	for plant in cup.gardens:
		_sapling(plant)
	if not cup.coop_mode:
		_stripe()


func _orbit() -> void:
	draw_rect(Rect2(0, 0, 960, 540), NIGHT)
	for i in range(0, 380, 4):
		var sky := Color("141438").lerp(Color("60458c"), pow(i / 380.0, 2))
		draw_rect(Rect2(0, 64 + i, 960, 4), sky)
	for i in 105:
		var p := Vector2(fposmod(i * 277.1, 960), 70 + fposmod(i * i * 23.7, 315))
		var glow := 0.6 + 0.3 * sin(_now * 2 + i)
		draw_circle(p, 1.8 if i % 9 == 0 else 0.8, Color(WHITE, glow))
		if i % 13 == 0:
			draw_line(p + Vector2(-4, 0), p + Vector2(4, 0), Color(WHITE, glow), 1)
			draw_line(p + Vector2(0, -5), p + Vector2(0, 5), Color(WHITE, glow), 1)
	var planet := Vector2(147, 154)
	draw_set_transform(planet, -0.29)
	draw_circle(Vector2.ZERO, 53, Color("713e82"))
	draw_circle(Vector2(-7, -6), 46, Color("ae5d97"))
	draw_arc(Vector2.ZERO, 50, 3.4, 5.6, 32, Color("ffac9a"), 5, true)
	draw_set_transform(planet, -0.29, Vector2(1, 0.23))
	draw_arc(Vector2.ZERO, 99, -0.6, PI + 0.6, 64, Color("f49497"), 22, true)
	draw_arc(Vector2.ZERO, 113, -0.3, PI + 0.3, 64, Color("ffcbac"), 4, true)
	draw_set_transform(Vector2.ZERO, 0)
	var horizon := Vector2(MID, 1342)
	draw_circle(horizon, 975, Color("403575"))
	draw_arc(horizon, 977, 4.15, 5.3, 64, Color("9773d6"), 6)
	draw_arc(horizon, 991, 4.15, 5.3, 64, Color("7968bc"), 2)
	for i in 16:
		var x := i * 65
		var height := 388 + sin(x * 0.25) * 11
		draw_circle(Vector2(x, height + 44), 56, RIM)
	draw_rect(Rect2(0, 408, 960, 32), RIM)


func _pyramid() -> void:
	var top := Vector2(60, 248)
	var east := Vector2(275, 415)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-122, 415), top, east
	]), Color("a75354"))
	draw_colored_polygon(PackedVector2Array([
		top, Vector2(24, 415), east
	]), Color("e99458"))
	for i in range(1, 6):
		var fraction := i / 6.0
		var start := top.lerp(Vector2(24, 415), fraction)
		draw_line(start, top.lerp(east, fraction), Color("c77556"), 3)
	draw_line(top, east, Color("ffe394"), 4)
	draw_colored_polygon(PackedVector2Array([
		top, Vector2(24, 281), Vector2(103, 281)
	]), GOLD)
	for i in 2:
		var y := 364 + 10 * i
		draw_colored_polygon(PackedVector2Array([
			Vector2(57 + i * 6, 415), Vector2(94, y), Vector2(131 - i * 6, 415)
		]), GOLD if i == 0 else NIGHT)
	draw_circle(Vector2(94, 398), 5, PINK)
	for i in 3:
		draw_rect(Rect2(0, 410 + i * 8, 307 - i * 13, 8), [RIM, NIGHT, RIM][i])


func _last_tree() -> void:
	var center := Vector2(859, 222)
	draw_circle(Vector2(867, 580), 232, MOSS)
	draw_arc(Vector2(867, 580), 235, 3.94, 5.14, 48, JADE, 8)
	draw_colored_polygon(PackedVector2Array([
		Vector2(788, 372), Vector2(838, 337), Vector2(849, 291), Vector2(806, 245),
		Vector2(817, 234), Vector2(854, 264), Vector2(852, 201), Vector2(891, 210),
		Vector2(876, 270), Vector2(931, 230), Vector2(940, 246), Vector2(880, 299),
		Vector2(886, 340), Vector2(934, 365), Vector2(867, 351)
	]), Color("652f4d"))
	draw_polyline(PackedVector2Array([
		Vector2(824, 357), Vector2(852, 338), Vector2(860, 298), Vector2(844, 273)
	]), Color("cc6c56"), 8)
	for i in 8:
		var p := center + Vector2.from_angle(i * TAU / 8) * Vector2(76, 39)
		var size := 43.0 + 8.0 * sin(i * 2.3 + 0.16 * sin(_now))
		draw_circle(p, size, MOSS)
		draw_circle(p - Vector2(3, 9), size * 0.85, JADE)
		draw_arc(p, size - 3, 3.8, 5.1, 12, Color("70ca81"), 6)
	draw_circle(center, 59, JADE)
	for offset in [Vector2(-64, 2), Vector2(21, -44), Vector2(70, 0)]:
		draw_circle(center + offset, 8, MOSS)
		draw_circle(center + offset - Vector2(2, 3), 6, SEED)


func _pitch() -> void:
	for i in 16:
		var color := Color("bd4662") if i % 2 == 0 else Color("305aab")
		draw_rect(Rect2(i * 60, 440, 60, 46), color)
		draw_rect(Rect2(i * 60, 440, 2, 46), GOLD)
		draw_rect(Rect2(i * 60, 446, 60, 6), Color(NIGHT, 0.35))
	draw_rect(Rect2(0, 432, 960, 8), NIGHT)
	draw_rect(Rect2(0, 438, 480, 5), GOLD)
	draw_rect(Rect2(480, 438, 480, 5), ICE)
	draw_rect(Rect2(0, 480, 960, 5), RIM)
	draw_rect(Rect2(0, 485, 960, 55), NIGHT)
	draw_dashed_line(Vector2(MID, 167), Vector2(MID, 375), Color(WHITE, 0.32), 2, 7)
	draw_rect(Rect2(465, 371, 30, 110), NIGHT)
	draw_rect(Rect2(474, 375, 12, 106), RIM)
	draw_circle(Vector2(MID, 371), 15, NIGHT)
	draw_circle(Vector2(MID, 371), 8, WHITE)
	if cup.state in [cup.State.READY, cup.State.LIVE]:
		var x: float = cup.landing_x() if cup.state == cup.State.LIVE else 220
		var col := GOLD if x < MID else ICE
		draw_line(Vector2(x - 30, 433), Vector2(x + 30, 433), col, 6)
		for side in [-1, 1]:
			var mark := Vector2(x + side * (30 + 4 * sin(_now * 8)), 426)
			draw_line(mark, mark + Vector2(side * 7, -8), col, 5)


func _stripe() -> void:
	var x: float = cup.target_x
	draw_rect(Rect2(x - 60, 440, 120, 40), LEAF)
	for i in 6:
		draw_rect(Rect2(x - 60 + i * 20, 440, 7, 40), Color(NIGHT, 0.12))
	draw_rect(Rect2(x - 60, 365, 120, 75), Color(LEAF, 0.16))
	for side in [-60, 60]:
		draw_dashed_line(Vector2(x + side, 369), Vector2(x + side, 439), LEAF, 3, 6)
	for i in 2:
		var y := 355 + i * 15 + 4 * sin(_now * 4)
		draw_polyline(PackedVector2Array([
			Vector2(x - 14, y), Vector2(x, y + 8), Vector2(x + 14, y)
		]), LEAF, 5)


func _sapling(p: Vector2) -> void:
	var bend: float = cup.sapling_bend(p)
	var top := p + Vector2(4 * sin(3 * _now + p.x) * (1.0 - bend * 0.6), -50.0 + bend * 16.0)
	var foliage := JADE if cup.decorative_trees else LEAF
	draw_line(p, top, NIGHT, 10)
	draw_line(p, top, foliage, 5)
	for side in [-1, 1]:
		var base := top + Vector2(0, 20)
		var tip := top + Vector2(side * (31.0 + bend * 11.0), -3.0 + bend * 10.0)
		draw_line(base, tip, MOSS, 16)
		draw_line(base, tip, foliage, 8)
	draw_circle(top, 15, NIGHT)
	draw_circle(top, 11, foliage)
	if not cup.decorative_trees:
		if bend > 0.05:
			draw_arc(top, 15.0 + bend * 6.0, PI * 1.15, PI * 1.85, 10, Color(WHITE, 0.35 + bend * 0.55), 3.0)
		draw_polyline(PackedVector2Array([
			top + Vector2(-6, 3), top + Vector2(0, -4), top + Vector2(6, 3)
		]), WHITE if bend > 0.25 else MOSS, 3)


func _seed() -> void:
	var p: Vector2 = cup.ball
	if cup.state == cup.State.READY:
		p.y += 5 * sin(_now * 4)
		for i in range(1, 15):
			var t := i / 15.0
			var drop := Vector2(-260 * t, 286 * t - 638 * t * (1 - t))
			_overlay.draw_circle(cup.ORIGIN + drop, 2, Color(WHITE, 0.6))
	elif cup.state == cup.State.LIVE:
		var dot_col: Color = GOLD if cup.velocity.x < 0.0 else ICE
		var horizon_steps: Array[float] = [0.14, 0.28, 0.42]
		for i in horizon_steps.size():
			var t: float = horizon_steps[i]
			var lead: Vector2 = cup.ball + cup.velocity * t + Vector2(0.0, 0.5 * cup.GRAVITY * t * t)
			if lead.y < cup.GROUND and lead.x > 20.0 and lead.x < 940.0:
				_overlay.draw_circle(lead, 2.2, Color(dot_col, 0.52 - float(i) * 0.1))
	for i in cup.trail.size():
		var fade: float = 1.0 - i / 10.0
		_overlay.draw_circle(cup.trail[i], 16 * fade, Color(LEAF, 0.25 * fade))
	_overlay.draw_circle(p, 29, Color(LEAF, 0.17))
	_overlay.draw_circle(p, 21, NIGHT)
	_overlay.draw_circle(p, 18, WHITE)
	_overlay.draw_circle(p, 15, SEED)
	_overlay.draw_circle(p - Vector2(3, 3), 12, GOLD)
	_overlay.draw_circle(p - Vector2(6, 7), 4, WHITE)
	var twig := p + Vector2(2, -15)
	for side in [-1, 1]:
		var tip := twig + Vector2(side * 12, -8)
		_overlay.draw_line(twig, tip, NIGHT, 11)
		_overlay.draw_line(twig, tip, LEAF, 6)


func _draw_overlay() -> void:
	_overlay.draw_rect(Rect2(0, 0, 960, 66), NIGHT)
	var header := "THE LAST TREE CUP   /   PLAIN COURT" if cup.decorative_trees else "THE LAST TREE CUP"
	_label(480, 29, header, 21, WHITE)
	if cup.is_match_point():
		var mp_col: Color = PINK if (not GameData.controls.reduced and sin(_now * 8.0) > 0.0) else GOLD
		_label(480, 54, "RALLY  %02d     /     MATCH POINT!" % cup.rally, 15, mp_col)
	else:
		_label(480, 54, "RALLY  %02d     /     FIRST TO 3" % cup.rally, 15, LEAF)
	for seat in 2:
		var color := GOLD if seat == 0 else ICE
		var x := 144 if seat == 0 else 816
		var name_text := "P%d" % (seat + 1)
		if seat == 1 and not cup.coop_mode:
			name_text = "PYRAMID"
		_label(x - 64, 41, name_text, 17, color)
		for i in 3:
			var pt := Vector2(x + 48 + 22 * i, 34)
			_overlay.draw_circle(pt, 8, RIM)
			if i < cup.scores[seat]:
				_overlay.draw_circle(pt, 7, color)
		_label(x + 9, 46, str(cup.scores[seat]), 34, WHITE)
	if not cup.coop_mode:
		var trick: String = cup.TRICKS[mini(2, cup.scores[0])]
		_label(cup.target_x, 467, trick, 17, NIGHT)
	if cup.state in [cup.State.READY, cup.State.LIVE, cup.State.PAUSED]:
		_seed()
	_controls()
	if cup.state == cup.State.READY:
		var serve := "Press RT to serve" if GameData.using_gamepad else "Press Right Arrow to serve"
		var help := "Land the seed on the green stripe"
		if cup.coop_mode:
			help = "Land the seed on your rival's side"
		_notice(serve, help)
	elif cup.state == cup.State.POINT:
		var help := "Decorative trees only — plain court" if cup.decorative_trees else "The new sapling springs one shot back"
		if cup.banner.begins_with("OFF"):
			help = "Try the move on the green stripe"
		_notice(cup.banner, help)
	elif cup.state == cup.State.LIVE and cup.last_shot:
		_overlay.draw_rect(Rect2(421, 318, 118, 29), NIGHT)
		_label(480, 339, cup.last_shot, 16, LEAF)
	if cup.state in [cup.State.PAUSED, cup.State.FINISHED]:
		_pause_menu()


func _controls() -> void:
	var hints := GameData.controls.hints(cup.coop_mode, GameData.using_gamepad, true)
	_label(480, 519, hints, 16, WHITE)


func _notice(title: String, help: String) -> void:
	_overlay.draw_rect(Rect2(274, 205, 412, 83), NIGHT)
	_overlay.draw_rect(Rect2(274, 205, 412, 3), LEAF)
	_label(480, 241, title, 24, WHITE)
	_label(480, 270, help, 17, LEAF)


func _pause_menu() -> void:
	_overlay.draw_rect(Rect2(0, 0, 960, 540), Color(NIGHT, 0.68))
	_overlay.draw_rect(Rect2(192, 164, 576, 216), NIGHT)
	_overlay.draw_rect(Rect2(192, 164, 576, 216), LEAF, false, 3)
	if SeatInput.reassign_mode:
		_label(480, 245, "P%d DISCONNECTED" % (SeatInput.disconnected_seat + 1), 25, GOLD)
		_label(480, 293, "Press A on a new pad or Enter for keyboard.", 18, WHITE)
		return
	var title := "TIME OUT" if cup.state == cup.State.PAUSED else str(cup.banner)
	_label(480, 213, title, 28, LEAF)
	var stats := "%d  :  %d      /      LONGEST RALLY  %d" % [
		cup.scores[0], cup.scores[1], cup.longest
	]
	_label(480, 253, stats, 18, WHITE)
	_label(480, 355, "Left / Right     Select with A or Enter", 15, WHITE)
