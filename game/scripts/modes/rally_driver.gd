extends RefCounted

enum Item { EMPTY, BATTERY, COCONUT, SHIELD }

const Course := preload("res://scripts/modes/rally_course.gd")
const Art := preload("res://scripts/modes/kart_art.gd")
const ITEMS := ["", "Battery", "Coconut", "Shield"]
const TRAITS := [
	"Quick starts", "Long boosts", "Sharp turns", "Quick starts", "Long boosts", "Sharp turns"
]
const AIR_TIME := 0.82

var id: int
var seat: int
var distance: float
var rider_x: float
var speed := 0.0
var lean := 0.0
var lift := 0.0
var boost := 0.0
var impact := 0.0
var shield := 0.0
var incoming := 0.0
var item := Item.EMPTY
var clock := 0.0
var finish_time := 0.0
var notice := ""
var notice_time := 0.0
var drift := 0.0
var draft := 0.0

var _launch := false
var _jump := 0.0
var _next := 0
var _parcels := 0
var _bump := 0.0
var _ai_lane := 0.0
var _ai_target := -1
var _ai_delay := 0.0


func _init(number: int, index: int, humans: int) -> void:
	id = number
	seat = index if index < humans else -1
	rider_x = -0.37 if index % 2 == 0 else 0.37
	distance = floorf(index / 2.0) * 12.0


func _tell(copy: String, sound := "banana") -> void:
	notice = copy
	notice_time = 0.8
	if seat >= 0:
		AudioEngine.play_synth(sound, 0.95, 1.1, -8)


func _boost(seconds: float, copy: String) -> void:
	boost = maxf(boost, seconds + (0.28 if id % 3 == 1 else 0.0))
	_tell(copy)


func apply_perfect_start() -> void:
	_boost(1.05, "Perfect start!")
	speed = maxf(speed, 48.0)


func hit() -> void:
	if shield > 0:
		shield = 0
		_tell("Blocked!")
	elif impact <= 0:
		impact = 0.65
		speed *= 0.42
		boost = 0
		drift = 0
		_tell("Ouch!", "punch")


func use_item(pack: Array) -> void:
	match item:
		Item.BATTERY:
			_boost(2.2, "Full charge!")
		Item.COCONUT:
			var target = null
			for other in pack:
				if other.distance <= distance or other.finish_time > 0:
					continue
				if target == null or other.distance < target.distance:
					target = other
			if target == null:
				if seat >= 0:
					_tell("No one ahead")
				return
			target.incoming = 0.8
			_tell("Sent to " + Art.NAMES[target.id])
		Item.SHIELD:
			shield = 6.0
			_tell("Insured!")
	item = Item.EMPTY


func _cross(gate: Dictionary, pack: Array) -> void:
	# Three painted crates share a single hit. The verge stays open.
	if gate.has("wall"):
		if gate.x != 0 or absf(rider_x) > 1:
			return
	elif absf(rider_x - gate.x) > 0.26:
		return
	match gate.kind:
		"parcel":
			if item != Item.EMPTY:
				return
			_parcels += 1
			var lead := 0.0
			for other in pack:
				lead = maxf(lead, other.distance - distance)
			item = [Item.COCONUT, Item.BATTERY, Item.SHIELD][(_parcels + id) % 3]
			if lead > 65:
				item = Item.BATTERY
			elif lead == 0 and item == Item.COCONUT:
				item = Item.SHIELD
			_ai_delay = 0.48
			_tell(ITEMS[item] + "!")
		"ramp":
			_jump = AIR_TIME
			_launch = gate.has("launch")
			_boost(1.45, "Express!" if absf(gate.x) > 1 else "Launch!")
		"crate":
			if lift < 0.32:
				hit()
			else:
				_boost(1.0, "Clean jump!")


func _traffic(delta: float, pack: Array) -> void:
	var following := false
	for other in pack:
		if other == self or other.finish_time > 0:
			continue
		var gap: float = other.distance - distance
		var side: float = rider_x - other.rider_x
		if gap > 3 and gap < 26 and absf(side) < 0.25:
			following = true
		if absf(gap) > 3 or absf(side) > 0.32 or lift > 0.2 or other.lift > 0.2:
			continue
		if _bump > 0 or other._bump > 0:
			continue
		var push := 0.17 if side >= 0 else -0.17
		rider_x += push
		other.rider_x -= push
		_bump = 0.4
		other._bump = 0.4
		if boost > 0 and other.boost == 0:
			other.hit()
		elif other.boost > 0 and boost == 0:
			hit()
	draft = maxf(0, draft + (delta if following else -delta * 2))
	if draft > 0.85:
		draft = 0
		_boost(0.85, "Slipstream!")


func drive(
	delta: float, course: Course, pack: Array, turn: float, hop: bool, slide: bool, use: bool
) -> void:
	if finish_time > 0:
		return
	clock += delta
	notice_time = maxf(0, notice_time - delta)
	_bump = maxf(0, _bump - delta)
	boost = maxf(0, boost - delta)
	impact = maxf(0, impact - delta)
	shield = maxf(0, shield - delta)
	if use:
		use_item(pack)
	if incoming > 0:
		incoming = maxf(0, incoming - delta)
		if incoming == 0:
			hit()
	_traffic(delta, pack)
	_jump = maxf(0, _jump - delta)
	if _jump == 0:
		_launch = false
	if hop and _jump == 0:
		_jump = AIR_TIME
	lift = 4 * (_jump / AIR_TIME) * (1 - _jump / AIR_TIME)
	var bend := course.bend(distance)
	if slide and absf(turn) > 0.25 and absf(bend) > 0.38:
		drift = minf(1, drift + delta * 1.6)
	elif not slide:
		if drift >= 1:
			_boost(1.1, "Drift boost!")
		drift = 0
	lean = move_toward(lean, turn, delta * (10 if turn else 15))
	var steering := 2.3 if id % 3 == 2 else 2.0
	if slide:
		steering *= 0.48
	rider_x += delta * (lean * steering - bend * 0.36)
	rider_x = clampf(rider_x, -1.52, 1.52)
	var on_cut := rider_x * course.side_road(distance) > 1.0
	var grass := absf(rider_x) > 1.0 and not on_cut and lift <= 0
	var cruise := 43.0 if seat >= 0 else 34.0 + course.route * 1.5 + id * 0.55
	if on_cut:
		cruise = 56
	if boost > 0:
		cruise = 66 if on_cut else 61
	elif grass:
		cruise = 27
	elif slide and absf(turn) < 0.25:
		cruise = 23
	# On the training road the crew ease off the throttle on launches.
	if seat < 0 and boost > 0:
		cruise -= (2 - course.route) * 4.0
	if impact > 0:
		cruise = 22
	speed = move_toward(speed, cruise, (43 if id % 3 == 0 else 34) * delta)
	# A spring-loaded ramp carries even a recovering kart over the wall.
	# At least 52 m/s clears 35 m in 41 ticks, before lift drops below 0.32.
	if _launch:
		speed = maxf(speed, 52)
	distance += speed * delta
	while _next < course.gates.size() and distance >= course.gates[_next].z:
		_cross(course.gates[_next], pack)
		_next += 1
	if distance >= Course.LENGTH:
		finish_time = clock - (distance - Course.LENGTH) / maxf(speed, 1.0)
		distance = Course.LENGTH
		_tell("Delivered!", "unlock")


func autopilot(delta: float, course: Course, pack: Array) -> void:
	# Decide once per row. Each rival has a preferred line and occasionally
	# misses a jump. They obey the same pickups, collisions and speed limits.
	if _ai_target != _next and _next < course.gates.size():
		_ai_target = _next
		var row: float = course.gates[_next].z
		var best := -INF
		for lane in Course.LANES:
			var weight := -absf(lane - rider_x) + 0.7 * sin(id * 21 + row + lane * 4)
			for i in range(_next, course.gates.size()):
				var gate := course.gates[i]
				if gate.z != row:
					break
				if gate.x == lane:
					weight += {"crate": -1.0, "parcel": 0.7, "ramp": 1.0, "finish": 0}[gate.kind]
			if weight > best:
				best = weight
				_ai_lane = lane
	var jump := false
	if _next < course.gates.size():
		var gate := course.gates[_next]
		jump = gate.kind == "crate" and gate.z - distance < 16 and (_next + id) % 3 != 0
	_ai_delay -= delta
	var turn := clampf((_ai_lane - rider_x) * 4, -1, 1)
	drive(delta, course, pack, turn, jump, false, item != Item.EMPTY and _ai_delay <= 0)
