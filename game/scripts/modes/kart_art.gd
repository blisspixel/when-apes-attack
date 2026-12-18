extends RefCounted

## The same six silhouettes are seen from the front in the pits and from
## behind on the road. Coordinates are relative to the rear axle's footprint.
const NAMES := ["Frodo", "Turbo", "Pip", "Dot", "Lou", "Bananalator"]
const COLORS := [
	Color("ff4446"),
	Color("0edccc"),
	Color("4e95ff"),
	Color("ff833b"),
	Color("90dc47"),
	Color("ba79ff")
]
const INK := Color("171329")
const GOLD := Color("ffcc28")
const CREAM := Color("fff6d2")
const FUR := [
	Color("8d472f"),
	Color("168b98"),
	Color("9c4b23"),
	Color("dc722c"),
	Color("526282"),
	Color("55335c")
]

# One shared silhouette lets the renderer batch clouds, wheels, crowd faces
# and shadows instead of tessellating a separate polygon for every spot.
static var _mask: ImageTexture


static func oval(c: CanvasItem, at: Vector2, radii: Vector2, shade: Color) -> void:
	if not _mask:
		var mask := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		mask.fill(Color(1, 1, 1, 0))
		for y in 256:
			var h := y - 127.5
			var w := roundi(sqrt(128 * 128 - h * h))
			mask.fill_rect(Rect2i(128 - w, y, w * 2, 1), Color.WHITE)
		_mask = ImageTexture.create_from_image(mask)
	c.draw_texture_rect(_mask, Rect2(at - radii, 2 * radii), false, shade)


static func dot(c: CanvasItem, at: Vector2, radius: float, shade: Color) -> void:
	oval(c, at, Vector2.ONE * radius, shade)


static func disc(c: CanvasItem, at: Vector2, radius: float, shade: Color) -> void:
	dot(c, at, radius + 4, INK)
	dot(c, at, radius, shade)


static func _shape(c: CanvasItem, path: Array, shade: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array(path), shade)
	path.append(path.front())
	c.draw_polyline(PackedVector2Array(path), INK, 4.0, true)


# Fig ordered a copy of the tram bench. Three slats, two iron legs and
# a missing corner on the top plank make the same shape at both scales.
static func bench(c: CanvasItem) -> void:
	for side in [-1, 1]:
		c.draw_rect(Rect2(68 * side - 6, -83, 12, 83), INK)
	for i in 3:
		var y := -85 + 26 * i
		var width := 186 if i == 0 else 196
		c.draw_rect(Rect2(-98, y, width, 24), INK)
		c.draw_rect(Rect2(-94, y + 4, width - 8, 16), Color("ff7725"))
		c.draw_rect(Rect2(-94, y + 4, width - 8, 4), GOLD)
		for side in [-1, 1]:
			dot(c, Vector2(side * 68, y + 12), 3, INK)


static func pilot(c: CanvasItem, id: int, front: bool, headgear := true) -> void:
	var fur: Color = FUR[id]
	var radius := 36 if id < 4 else 41
	var skin := Color("ffc37c") if id != 5 else Color("e298a0")
	for side in [-1, 1]:
		var ear := Vector2(side * radius, -4)
		disc(c, ear, 14 if id >= 2 else 8, fur)
		dot(c, ear, 8 if id >= 2 else 5, skin)
	disc(c, Vector2(0, -9), radius, fur)
	c.draw_arc(Vector2(0, -9), radius - 6, 3.45, 4.75, 12, fur.lightened(0.35), 5)
	if front:
		for side in [-1, 1]:
			dot(c, Vector2(side * 12, -10), 18, skin)
			if id != 1:
				dot(c, Vector2(side * 12, -8), 10, CREAM)
				dot(c, Vector2(side * 10, -7), 6, INK)
				dot(c, Vector2(side * 10 - 2, -9), 2, Color.WHITE)
				c.draw_line(Vector2(side * 22, -21), Vector2(side * 5, -17), INK, 5)
		dot(c, Vector2(0, 13), 21, skin)
		if id >= 2:
			dot(c, Vector2(-4, 4), 2, INK)
			dot(c, Vector2(4, 4), 2, INK)
		c.draw_arc(Vector2(-1, 6), 16, 0.35, 2.55, 12, INK, 7, true)
		c.draw_arc(Vector2(-1, 6), 16, 0.51, 2.4, 12, CREAM, 3, true)
	if not headgear:
		return
	match id:
		0:
			_shape(
				c,
				[
					Vector2(-36, -19),
					Vector2(-40, -45),
					Vector2(-17, -38),
					Vector2(-22, -57),
					Vector2(4, -42),
					Vector2(29, -49),
					Vector2(36, -22),
					Vector2(14, -28),
					Vector2(0, -18),
					Vector2(-6, -27)
				],
				fur
			)
		1:
			c.draw_arc(Vector2(0, -8), 31, PI, TAU, 18, COLORS[1], 12)
			c.draw_rect(Rect2(-34, -24, 68, 25), INK)
			c.draw_rect(Rect2(-28, -19, 56, 13), Color("56d5ff") if front else GOLD)
			c.draw_line(Vector2(-21, -7), Vector2(-10, -19), CREAM, 5)
		2:
			c.draw_arc(Vector2(0, -16), 23, PI, TAU, 16, COLORS[0], 37)
			c.draw_line(Vector2(-43, -20), Vector2(57, -20), INK, 12)
			c.draw_line(Vector2(-40, -21), Vector2(53, -21), COLORS[0], 6)
			disc(c, Vector2(-2, -53), 5, GOLD)
		3:
			c.draw_line(Vector2(-39, -24), Vector2(39, -24), GOLD, 12)
			for x in [-16, 16]:
				disc(c, Vector2(x, -33), 14, COLORS[1])
				dot(c, Vector2(x - 4, -37), 5, CREAM)
		4:
			c.draw_arc(Vector2(0, -18), 24, PI, TAU, 16, GOLD, 41)
			c.draw_rect(Rect2(-48, -28, 96, 12), INK)
			c.draw_rect(Rect2(-45, -28, 90, 8), GOLD)
			c.draw_rect(Rect2(-8, -62, 16, 28), Color("ed8b21"))
		5:
			_shape(
				c,
				[
					Vector2(-35, -29),
					Vector2(-43, -69),
					Vector2(-17, -47),
					Vector2(-2, -80),
					Vector2(17, -49),
					Vector2(42, -68),
					Vector2(33, -29)
				],
				GOLD
			)
			disc(c, Vector2(0, -44), 7, COLORS[0])


static func kart(
	c: CanvasItem, transform: Transform2D, id: int, front := false, boost := false
) -> void:
	c.draw_set_transform_matrix(transform)
	var paint: Color = COLORS[id]
	var wheel := 60 if id < 2 else 42
	for side in [-1, 1]:
		var x: int = side * 57
		c.draw_rect(Rect2(x - 16, -wheel, 32, wheel), INK)
		for j in 3:
			c.draw_line(
				Vector2(x - 11, j * 10 - 34), Vector2(x + 10, j * 10 - 30), Color("4b4b63"), 5
			)
		if id < 2:
			c.draw_rect(Rect2(x - 6, -wheel + 4, 11, wheel - 9), paint)
	c.draw_rect(Rect2(-44, -70, 88, 48), INK)
	c.draw_rect(Rect2(-37, -66, 74, 48), paint)
	c.draw_set_transform_matrix(transform.translated_local(Vector2(0, -87)))
	pilot(c, id, front)
	c.draw_set_transform_matrix(transform)
	for side in [-1, 1]:
		disc(c, Vector2(side * 39, -51), 11, paint)
	_shape(c, [Vector2(-55, -43), Vector2(55, -43), Vector2(47, -5), Vector2(-47, -5)], paint)
	c.draw_line(Vector2(-49, -36), Vector2(49, -36), paint.lightened(0.52), 6)
	c.draw_rect(Rect2(-53, -15, 106, 11), INK)
	c.draw_rect(Rect2(-49, -13, 98, 5), Color("b1bfd1"))
	if id == 1 and not front:
		c.draw_rect(Rect2(-24, -57, 48, 40), INK)
		c.draw_rect(Rect2(-20, -53, 40, 33), GOLD)
		c.draw_line(Vector2(-20, -52), Vector2(0, -33), INK, 3)
		c.draw_line(Vector2(0, -33), Vector2(20, -52), INK, 3)
	else:
		disc(c, Vector2(0, -28), 14, CREAM)
		c.draw_string(
			ThemeDB.fallback_font,
			Vector2(-14, -21),
			str(id + 1),
			HORIZONTAL_ALIGNMENT_CENTER,
			28,
			19,
			INK
		)
	for side in [-1, 1]:
		var light := Vector2(side * 36, -24)
		disc(c, light, 8, CREAM if front else Color("ff4724"))
		if boost:
			_shape(
				c,
				[light + Vector2(-11, 0), light + Vector2(0, 56), light + Vector2(11, 0)],
				Color("14e9ff")
			)
			c.draw_line(light, light + Vector2(0, 24), CREAM, 9)
	c.draw_set_transform(Vector2.ZERO, 0)
