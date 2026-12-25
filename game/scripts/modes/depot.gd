extends RefCounted
## One reversible Truck chase bookmark. It has no access to the campaign writer.

const HEADER := "SILVERBACK-1"
const MAX_BYTES := 80


static func path() -> String:
	return GameData.save_path + ".depot"


static func read() -> Dictionary:
	var file_name := path()
	if not GameData.Guard.direct_path(file_name) or not FileAccess.file_exists(file_name):
		return {}
	var file := FileAccess.open(file_name, FileAccess.READ)
	if not file or file.get_length() > MAX_BYTES:
		return {}
	var bytes := file.get_buffer(file.get_length())
	return _decode(bytes)


static func _decode(bytes: PackedByteArray) -> Dictionary:
	if 0 in bytes:
		return {}
	var parts := bytes.get_string_from_ascii().split(" ")
	if parts.size() != 5 or parts[0] != HEADER:
		return {}
	for i in range(1, 5):
		if parts[i].length() > 9 or not parts[i].is_valid_int() or int(parts[i]) < 0:
			return {}
	var ms := int(parts[1])
	var belt := int(parts[2])
	var actor := int(parts[3]) - 1
	if ms <= 0 or belt > ms or actor > 1 or (belt > 0 and actor < 0):
		return {}
	return {
		"clock": ms * 0.001, "shortcut": belt * 0.001, "power_seat": actor, "spills": int(parts[4])
	}


static func record(game: Node) -> bool:
	var dest := path()
	var pending := dest + ".tmp"
	if GameData._should_skip_disk_save() or not GameData.Guard.direct_path(dest):
		return false
	# Preserve an incompatible bookmark for its original build.
	if FileAccess.file_exists(dest) and read().is_empty():
		return false
	if not GameData.Guard.prepare_temp(pending):
		return false
	var text := (
		"%s %d %d %d %d"
		% [
			HEADER,
			roundi(game.clock * 1000),
			roundi(game.shortcut * 1000),
			game.power_seat + 1,
			game.spills
		]
	)
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(text)
	var write_err := file.get_error()
	file.close()
	if write_err != OK or FileAccess.get_file_as_string(pending) != text:
		DirAccess.remove_absolute(pending)
		return false
	if DirAccess.rename_absolute(pending, dest) != OK:
		DirAccess.remove_absolute(pending)
		return false
	return true


static func finish(snapshot: Dictionary) -> void:
	if not snapshot.is_empty() and read() == snapshot:
		DirAccess.remove_absolute(path())
