extends RefCounted
## Player data and verifier output must never share a directory.

const LIMIT := 256 * 1024
const WINDOWS_RESERVED := [
	"CON", "PRN", "AUX", "NUL",
	"COM1", "COM2", "COM3", "COM4", "COM5", "COM6", "COM7", "COM8", "COM9",
	"LPT1", "LPT2", "LPT3", "LPT4", "LPT5", "LPT6", "LPT7", "LPT8", "LPT9",
]


static func _absolute(path: String) -> String:
	var absolute := ProjectSettings.globalize_path(path.replace("\\", "/"))
	if not absolute.is_absolute_path():
		var cwd := DirAccess.open(".")
		if cwd != null:
			absolute = cwd.get_current_dir().path_join(absolute)
	return absolute.simplify_path()


static func canonical(path: String) -> String:
	return _absolute(path).trim_suffix("/").to_lower()


# Check actual path components before opening a predictable output for writing.
# DirAccess.is_link also catches dangling links. Never resolve relative to a link.
static func direct_path(path: String) -> bool:
	if path.is_empty() or path != path.strip_edges():
		return false
	for i in path.length():
		if path.unicode_at(i) < 32:
			return false
	if ".." in path.replace("\\", "/").split("/"):
		return false
	var target := _absolute(path)
	if OS.get_name() == "Windows":
		if target.begins_with("//") or ":" in target.substr(2):
			return false
	while target.get_file() != "":
		var name := target.get_file()
		var parent := target.get_base_dir()
		if parent == target or name.ends_with(".") or name.ends_with(" "):
			return false
		if OS.get_name() == "Windows" and name.get_slice(".", 0).to_upper() in WINDOWS_RESERVED:
			return false
		if DirAccess.dir_exists_absolute(parent):
			var dir := DirAccess.open(parent)
			if not dir or dir.is_link(name):
				return false
		target = parent
	return true


static func writable_save(path: String) -> bool:
	for suffix in ["", ".bak", ".tmp", ".ghost", ".ghost.tmp", ".depot", ".depot.tmp"]:
		if not direct_path(path + suffix):
			return false
	return true


# Remove a stale staging entry without opening its contents, including hard links.
static func prepare_temp(path: String) -> bool:
	if not direct_path(path) or DirAccess.dir_exists_absolute(path):
		return false
	return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path) == OK


static func profile(path: String) -> bool:
	var root := canonical("user://")
	var target := canonical(path)
	return target == root or target.begins_with(root + "/")


static func safe_outputs(args: PackedStringArray, save: String) -> bool:
	var path := canonical(save)
	var reserved := [path]
	for suffix in [".bak", ".tmp", ".ghost", ".ghost.tmp", ".depot", ".depot.tmp"]:
		reserved.append(path + suffix)
	for i in args.size():
		var key := args[i].get_slice("=", 0)
		if key not in ["--receipt-out", "--reopen-out", "--receipt-dir"]:
			continue
		var arg := args[i].trim_prefix(key + "=")
		if args[i] == key:
			arg = args[i + 1] if i + 1 < args.size() else ""
		if not direct_path(arg) or profile(arg) or canonical(arg) in reserved:
			return false
		if key != "--receipt-dir":
			if FileAccess.file_exists(arg):
				return false
		else:
			var names := ["chapter_receipt.json", "chapter_receipt.md", "chapter_replay.json"]
			if "--capture-visuals" in args:
				names.append_array(
					[
						"01-title-remake-vs-archive.png",
						"02-act1-hover-wheelie-cue.png",
						"03-act1-locked-gate.png",
						"04-act1-shop-to-act2.png",
						"05-museum-isolated.png"
					]
				)
			for file in names:
				var child := arg.path_join(file)
				if (
					canonical(child) in reserved
					or not direct_path(child)
					or FileAccess.file_exists(child)
				):
					return false
	return true


static func number(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and absf(value) < 9.0e18)


static func counter(cfg: ConfigFile, key: String, errors: Array[String]) -> int:
	var fallback := 3 if key == "lives" else 0
	var value: Variant = cfg.get_value("campaign_checkpoint", key, fallback)
	var minimum := 1 if key == "lives" else 0
	if not number(value) or value < minimum or value > 2147483647:
		errors.append("campaign_checkpoint." + key)
		return fallback
	return int(value)


# Only accept the game's primitive, single-line dialect before ConfigFile parses
# it. The general Variant grammar also supports objects and resource constructors.
static func valid_ini(raw: String) -> bool:
	var section := ""
	var seen := {}
	var fields := {}
	var array := r"\[[^\[\](){}\\]*\]"
	var typed := r"Array\[(?:int|String)\]\(" + array + r"\)"
	var scalar := r'[a-zA-Z0-9.+_-]+|"[^"\\]*"'
	var simple := RegEx.create_from_string("^(?:%s|%s|%s)$" % [scalar, array, typed])
	var key := RegEx.create_from_string("^[a-zA-Z0-9_]+$")
	for row in raw.split("\n"):
		var line := row.strip_edges()
		if line.is_empty() or line.begins_with(";") or line.begins_with("#"):
			continue
		if line.begins_with("[") and line.ends_with("]"):
			if section != "" and fields.is_empty():
				return false
			section = line.substr(1, line.length() - 2)
			if not key.search(section) or seen.has(section):
				return false
			fields = {}
			seen[section] = fields
			continue
		var pair := line.split("=", true, 1)
		if section.is_empty() or pair.size() != 2 or not key.search(pair[0].strip_edges()):
			return false
		var field := pair[0].strip_edges()
		if fields.has(field) or not simple.search(pair[1].strip_edges()):
			return false
		fields[field] = true
	var known := ["settings", "stats", "campaign", "campaign_checkpoint"]
	if fields.is_empty() or not known.any(func(name): return seen.has(name)):
		return false
	return not seen.has("campaign_checkpoint") or seen.campaign_checkpoint.has("stage_index")
