extends SceneTree
## Two separate processes. A new project avoids loading the campaign autoloads.
const Room := preload("res://room.gd")
const INK := Color("11162d")
const GOLD := Color("ffdc49")
const SEA := Color("70f4d1")
var room := Room.new()
var canvas := Node2D.new()
var grip := false
var last_key := false
var shown := [float(Room.PICKUP), float(Room.POWER_X)]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0] not in ["host", "join"]:
		printerr("Choose host or join")
		quit(2)
		return
	var host := args[0] == "host"
	var pin := (
		Crypto.new().generate_random_bytes(16).hex_encode()
		if host
		else OS.get_environment("WAA_ROOM")
	)
	if not room.start(host, pin, 43360):
		printerr("Supply WAA_ROOM in the guest terminal and check that the host port is free.")
		quit(2)
		return
	if host:
		print("Local guest code for this run only: ", room.invite)
	root.title = "Delivery bay   /   P1 host" if host else "Delivery bay   /   P2 guest"
	canvas.draw.connect(_draw_room)
	root.add_child.call_deferred(canvas)


func _physics_process(_delta: float) -> bool:
	if Input.is_key_pressed(KEY_ESCAPE):
		return true
	var key := Input.is_key_pressed(KEY_SPACE)
	if key and not last_key:
		grip = not grip
	last_key = key
	var axis := int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A))
	room.step(axis, grip)
	for i in 2:
		shown[i] = lerpf(shown[i], float(room.positions[i]), 0.48)
	canvas.queue_redraw()
	return false


func _finalize() -> void:
	room.close()


func _line(x: int, y: int, s: String, size: int = 18, color := Color.WHITE) -> void:
	canvas.draw_string(
		ThemeDB.fallback_font, Vector2(x - 450, y), s, HORIZONTAL_ALIGNMENT_CENTER, 900, size, color
	)


func _draw_room() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 440), INK)
	var phase := "P1   /   HOST" if room.host else "P2   /   GUEST"
	var job := "Take the box right. Your partner powers the plate."
	if room.deliveries == 3:
		job = "Fig received all three boards."
	elif room.left:
		job = "Host left. Close with Esc."
	elif not room.connected:
		job = "Waiting for a partner on this machine."
	_line(450, 46, "DELIVERY BAY    /    " + phase, 24, GOLD)
	_line(450, 84, job)
	_line(
		450,
		127,
		(
			"P1    %d          %d / 3          %d    P2"
			% [room.scores[0], room.deliveries, room.scores[1]]
		),
		22,
		SEA
	)
	canvas.draw_rect(Rect2(40, 306, 820, 12), Color("637597"))
	for i in 3:
		var x: int = [Room.PICKUP, Room.POWER_X, Room.DOCK][i]
		_line(x, 348, ["BOX", "POWER", "LIFT"][i], 17, GOLD)
	canvas.draw_rect(Rect2(398, 298, 104, 14), SEA if room.powered else GOLD)
	if not room.powered:
		canvas.draw_rect(Rect2(612, 204, 15, 100), Color("d43d46"))
	for i in 2:
		var x: float = shown[i]
		var paint := GOLD if i == 0 else SEA
		canvas.draw_circle(Vector2(x, 276), 25, paint)
		_line(roundi(x), 282, "P%d" % (i + 1), 17, INK)
		for side in [-1, 1]:
			canvas.draw_circle(Vector2(x + side * 22, 296), 10, Color.WHITE)
	if room.deliveries < 3:
		var box_x: float = shown[room.owner] if room.owner >= 0 else Room.PICKUP
		canvas.draw_rect(Rect2(box_x - 37, 191, 74, 46), Color("ff8633"))
		_line(roundi(box_x), 222, "FIG", 18, INK)
	_line(
		450,
		400,
		"A / D   Steer       Space   Grip %s       Esc   Leave" % ("ON" if grip else "OFF"),
		17
	)
