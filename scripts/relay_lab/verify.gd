extends SceneTree
const Room := preload("res://room.gd")
var host := Room.new()
var guest := Room.new()
var failed := false
var code := Crypto.new().generate_random_bytes(16).hex_encode()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, copy: String) -> void:
	failed = failed or not ok
	print("[BAY] ", "PASS " if ok else "FAIL ", copy)


func _pump(ticks: int, a := 0, b := 0, hold1 := false, hold2 := false) -> void:
	for i in ticks:
		host.step(a, hold1)
		guest.step(b, hold2)
		await process_frame


func _station(target: int, hold: bool) -> void:
	for i in 100:
		var diff: int = target - host.positions[1]
		if absi(diff) < 18:
			break
		await _pump(1, 0, signi(diff), hold, false)
	await _pump(6, 0, 0, hold, false)


func _run() -> void:
	if not host.start(true, code, 0) or not guest.start(false, code, host.port):
		quit(2)
		return
	_check(not Room.new().start(false, "abc", host.port), "Refuse a bad invitation")
	await _pump(12)
	_check(host.connected and guest.connected, "Loopback handshake")
	host.poll()
	var wire := guest.packet(0, false)
	_check(not host.accept(wire.to_ascii_buffer(), guest.port), "Reject duplicate input")
	guest.serial += 1
	wire = guest.packet(1, true)
	for raw in [
		wire.replace("BAY1", "BAY0"),
		wire.replace(code, "x".repeat(32)),
		wire + " 999",
		"bad",
		"x".repeat(400),
		wire.substr(0, wire.length() - 1) + "5"
	]:
		_check(
			not host.accept(raw.to_ascii_buffer(), guest.port),
			"Reject malformed or incompatible datagram"
		)
	_check(not host.accept(wire.to_ascii_buffer(), guest.port + 1), "Ignore another peer")
	_check(host.accept(wire.to_ascii_buffer(), guest.port), "Fresh input accepted")
	for i in 22:
		host.step(0, false)
	var held_pos: int = host.positions[1]
	for i in Room.TIMEOUT:
		host.step(0, false)
	_check(
		not host.connected and host.positions[1] == held_pos, "Lost input expires and host freezes"
	)
	await _pump(14)
	_check(host.connected and guest.connected, "Late packets give way to new state")
	await _station(Room.PICKUP, false)
	_check(absi(host.positions[1] - Room.PICKUP) < 45, "Guest at box before tie")
	await _pump(8, 0, 0, true, true)
	_check(host.owner == 0 and guest.owner == 0, "One owner on simultaneous pickup")
	await _pump(92, 1, 0, true, false)
	_check(host.positions[0] == 600 and host.deliveries == 0, "Unpowered gate stops carrier")
	await _station(Room.POWER_X, true)
	await _pump(40, 1, 0, true, false)
	_check(host.deliveries == 1 and guest.deliveries == 1, "Powered delivery credited once")
	var old_port := guest.port
	guest.serial += 20
	var stale := guest.packet(0, false)
	guest.close()
	for i in 12:
		host.step(0, false)
		await process_frame
	_check(not host.connected and host.deliveries == 1, "Departure retains room checkpoint")
	guest = Room.new()
	_check(guest.start(false, code, host.port), "New guest socket")
	await _pump(12)
	_check(
		guest.deliveries == 1 and not host.accept(stale.to_ascii_buffer(), old_port),
		"Reconnect ignores old session"
	)
	for i in 520:
		var active := host.deliveries == 1
		var driver := 1 if active else 0
		var movement := [0, 0]
		for seat in 2:
			var target := Room.POWER_X
			if seat == driver:
				target = Room.DOCK + 18 if host.owner == seat else Room.PICKUP
			var dx: int = target - host.positions[seat]
			movement[seat] = signi(dx) if absi(dx) > 9 else 0
		if host.deliveries >= 3:
			break
		host.step(movement[0], driver == 0)
		# Deterministic loss on one in five guest sends.
		if i % 5 != 1:
			guest.step(movement[1], driver == 1)
		await process_frame
	await _pump(10)
	_check(
		host.scores == [2, 1] and host.scores == guest.scores and guest.deliveries == 3,
		"Both clients converge under packet loss"
	)
	host.close()
	for i in 12:
		guest.step(0, false)
		await process_frame
	_check(guest.left and not guest.connected, "Host departure ends play")
	guest.close()
	_check(host.partner == 0 and guest.partner == 0, "Closing clears peer state")

	# Verify bounded poll drain survives >16 bad datagrams followed by a valid update
	var h2 := Room.new()
	var g2 := Room.new()
	var c2 := Crypto.new().generate_random_bytes(16).hex_encode()
	if h2.start(true, c2, 0) and g2.start(false, c2, h2.port):
		for _i in 24:
			g2.send("BAD")
		g2.serial += 1
		g2.send(g2.packet(1, false))
		h2.poll()
		_check(h2.connected and h2.remote_axis == 1, "Flood drain accepts valid trailing packet")
	h2.close()
	g2.close()
	if not failed:
		print("[BAY] ALL CHECKS PASSED")
	quit(1 if failed else 0)
