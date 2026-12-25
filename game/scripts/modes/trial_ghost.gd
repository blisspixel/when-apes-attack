extends RefCounted

## Per-physics-tick samples, never deserialized as engine objects. Bump COURSE
## when gates change and PHYSICS when movement, timing or pickups change.
const Guard := preload("res://scripts/autoload/save_guard.gd")
const COURSE := 1
const PHYSICS := 1
const MAGIC := 0x57414147
const HEADER := 16
const LIMIT := 14400
const STRIDE := 12

var path: String
var frames := PackedVector3Array()
var attempt := PackedVector3Array()
var visible := true


func _init(file: String) -> void:
	path = file
	frames = read_best(path)


func read_best(file: String) -> PackedVector3Array:
	var empty := PackedVector3Array()
	if file.is_empty() or not Guard.direct_path(file) or not FileAccess.file_exists(file):
		return empty
	var parent := file.get_base_dir()
	var dir := DirAccess.open("." if parent.is_empty() else parent)
	if dir == null or dir.is_link(file.get_file()):
		return empty
	var f := FileAccess.open(file, FileAccess.READ)
	if not f or f.get_length() < HEADER:
		return empty
	var size := f.get_length() - HEADER
	if size <= 0 or size > LIMIT * STRIDE or size % STRIDE != 0:
		return empty
	for expected in [MAGIC, COURSE, PHYSICS, Engine.physics_ticks_per_second]:
		if f.get_32() != expected:
			return empty
	var bytes := f.get_buffer(size)
	if bytes.size() != size:
		return empty
	return _validate(bytes.to_vector3_array())


func _validate(samples: PackedVector3Array) -> PackedVector3Array:
	var empty := PackedVector3Array()
	var last := 0.0
	for point in samples:
		if not point.is_finite() or point.x <= last or point.x - last > 1.01:
			return empty
		if absf(point.y) > 1 or point.z < 0 or point.z > 1:
			return empty
		last = point.x
	return samples if last == 1800.0 else empty


func record(metres: float, lane: float, height: float) -> void:
	if attempt.size() < LIMIT:
		attempt.append(Vector3(metres, lane, height))


func is_record() -> bool:
	return (
		not attempt.is_empty()
		and attempt[-1].x == 1800.0
		and (frames.is_empty() or attempt.size() < frames.size())
	)


func promote() -> bool:
	if not is_record():
		return false
	frames = attempt.duplicate()
	if path.is_empty():
		return true
	var pending := path + ".tmp"
	if not Guard.direct_path(path) or not Guard.prepare_temp(pending):
		return false
	var f := FileAccess.open(pending, FileAccess.WRITE)
	if not f:
		return false
	for n in [MAGIC, COURSE, PHYSICS, Engine.physics_ticks_per_second]:
		f.store_32(n)
	f.store_buffer(frames.to_byte_array())
	var write_err := f.get_error()
	f.flush()
	f.close()
	if write_err != OK or read_best(pending) != frames or DirAccess.rename_absolute(pending, path) != OK:
		DirAccess.remove_absolute(pending)
		return false
	return true


func sample() -> Vector3:
	var tick := attempt.size() - 1
	if not visible or tick < 0 or frames.is_empty():
		return Vector3.ZERO
	return frames[mini(tick, frames.size() - 1)]


func split_time(metres: float) -> float:
	var tick_rate := float(Engine.physics_ticks_per_second)
	for i in frames.size():
		if frames[i].x >= metres:
			return float(i + 1) / tick_rate
	return 0.0
