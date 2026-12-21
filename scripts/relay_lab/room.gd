extends RefCounted
## Developer-only loopback experiment. Never parse network data as Godot Variants.
const LOCAL := "127.0.0.1"
const VERSION := "BAY1"
const TIMEOUT := 90
const POWER_X := 450
const PICKUP := 110
const DOCK := 780
const MAX_STEP := 6

var socket := PacketPeerUDP.new()
var host := false
var invite := ""
var port := 0
var partner := 0
var serial := 0
var received := -1
var quiet := TIMEOUT
var connected := false
var left := false
var positions := [PICKUP, POWER_X]
var owner := -1
var deliveries := 0
var powered := false
var scores := [0, 0]
var remote_axis := 0
var remote_grip := false
var _guest_id := ""
var _retired := {}


func start(is_host: bool, code: String, host_port: int) -> bool:
	if code.length() != 32 or not code.is_valid_hex_number() or host_port < 0 or host_port > 65535:
		return false
	if not is_host and host_port == 0:
		return false
	if socket.bind(host_port if is_host else 0, LOCAL, 8192) != OK:
		return false
	invite = code
	host = is_host
	port = socket.get_local_port()
	if not host:
		partner = host_port
		_guest_id = Crypto.new().generate_random_bytes(8).hex_encode()
	return true


func close() -> void:
	if socket.is_bound() and partner != 0:
		serial += 1
		send(_header() + " bye")
	socket.close()
	connected = false
	partner = 0


func _header() -> String:
	return "%s %s %s %d" % [VERSION, invite, _guest_id, serial]


func send(text: String) -> void:
	if partner > 0 and socket.set_dest_address(LOCAL, partner) == OK:
		socket.put_packet(text.to_ascii_buffer())


func packet(axis: int, grip: bool) -> String:
	if not host:
		return _header() + " %d %d" % [axis, int(grip)]
	return (
		_header()
		+ (
			" %d %d %d %d %d %d"
			% [positions[0], positions[1], owner + 1, int(powered), scores[0], scores[1]]
		)
	)


func _const_eq(a: String, b: String) -> bool:
	var diff := a.length() ^ b.length()
	for i in mini(a.length(), b.length()):
		diff |= a.unicode_at(i) ^ b.unicode_at(i)
	return diff == 0


func _accepts(parts: PackedStringArray, source: int) -> bool:
	if parts.size() not in [5, 6 if host else 10]:
		return false
	if (
		parts[0] != VERSION
		or not _const_eq(parts[1], invite)
		or parts[2].length() != 16
		or not parts[2].is_valid_hex_number()
	):
		return false
	if parts.size() == 5 and parts[4] != "bye":
		return false
	var same_guest := _const_eq(parts[2], _guest_id)
	if not host or connected or same_guest or parts.size() == 5:
		if source != partner or not same_guest:
			return false
	elif _retired.has(parts[2]) or _retired.size() >= 32:
		return false
	return _values_in_range(parts) and (not same_guest or int(parts[3]) > received)


func _values_in_range(parts: PackedStringArray) -> bool:
	var low := [1, -1, 0] if host else [1, 40, 40, 0, 0, 0, 0]
	var high := [999999999, 1, 1] if host else [999999999, 860, 860, 2, 1, 3, 3]
	for i in range(3, 4 if parts.size() == 5 else parts.size()):
		var part := parts[i]
		if part.length() > 9 or not part.is_valid_int():
			return false
		var value := int(part)
		if value < low[i - 3] or value > high[i - 3]:
			return false
	if parts.size() == 10 and int(parts[8]) + int(parts[9]) > 3:
		return false
	return true


func accept(bytes: PackedByteArray, source: int) -> bool:
	if left or bytes.size() > 128 or 0 in bytes:
		return false
	var parts := bytes.get_string_from_ascii().split(" ")
	if not _accepts(parts, source):
		return false
	if parts.size() == 5:
		connected = false
		left = not host
		quiet = TIMEOUT
		received = int(parts[3])
		return true
	if host:
		if _guest_id != "" and parts[2] != _guest_id:
			_retired[_guest_id] = true
		_guest_id = parts[2]
		partner = source
		remote_axis = int(parts[4])
		remote_grip = parts[5] == "1"
	else:
		positions = [int(parts[4]), int(parts[5])]
		owner = int(parts[6]) - 1
		powered = parts[7] == "1"
		scores = [int(parts[8]), int(parts[9])]
		deliveries = scores[0] + scores[1]
	connected = true
	quiet = 0
	received = int(parts[3])
	return true


func poll() -> void:
	quiet += 1
	for i in mini(64, socket.get_available_packet_count()):
		var bytes := socket.get_packet()
		if socket.get_packet_ip() == LOCAL:
			accept(bytes, socket.get_packet_port())
	if quiet >= TIMEOUT:
		connected = false


func step(axis: int, grip: bool) -> void:
	if left:
		return
	poll()
	serial += 1
	if host and connected and quiet < 12 and deliveries < 3:
		_advance([axis, remote_axis], [grip, remote_grip])
	if (not host or connected) and serial % 2 == 0:
		send(packet(axis, grip))


func _advance(axes: Array, grips: Array) -> void:
	# The plate needs the free rider. Carrier priority alternates on a tie.
	for seat in 2:
		positions[seat] = clampi(positions[seat] + axes[seat] * MAX_STEP, 40, 860)
	if owner >= 0 and not grips[owner]:
		owner = -1
	if owner < 0:
		for index in 2:
			var seat := (deliveries + index) % 2
			if grips[seat] and absi(positions[seat] - PICKUP) <= 50:
				owner = seat
				break
	powered = owner >= 0 and absi(positions[1 - owner] - POWER_X) <= 52
	if owner >= 0 and not powered:
		positions[owner] = mini(positions[owner], 600)
	if owner >= 0 and powered and positions[owner] >= DOCK:
		scores[owner] += 1
		deliveries += 1
		owner = -1
		powered = false
