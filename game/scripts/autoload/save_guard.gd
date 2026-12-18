extends RefCounted
## Player data and verifier output must never share a directory.

const LIMIT := 256 * 1024


static func canonical(path: String) -> String:
	var absolute := ProjectSettings.globalize_path(path.replace("\\", "/"))
	if not absolute.is_absolute_path():
		absolute = DirAccess.open(".").get_current_dir().path_join(absolute)
	return absolute.simplify_path().trim_suffix("/").to_lower()


static func profile(path: String) -> bool:
	var root := canonical("user://")
	var target := canonical(path)
	return target == root or target.begins_with(root + "/")


static func safe_outputs(args: PackedStringArray, save: String) -> bool:
	var path := canonical(save)
	for i in args.size():
		var key := args[i].get_slice("=", 0)
		if key not in ["--receipt-out", "--reopen-out", "--receipt-dir"]:
			continue
		var arg := args[i].trim_prefix(key + "=")
		if args[i] == key:
			arg = args[i + 1] if i + 1 < args.size() else ""
		arg = arg.strip_edges()
		if arg.is_empty() or profile(arg) or canonical(arg) in [path, path + ".bak", path + ".tmp"]:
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
	var section := false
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
			if not key.search(line.substr(1, line.length() - 2)):
				return false
			section = true
			continue
		var pair := line.split("=", true, 1)
		if not section or pair.size() != 2 or not key.search(pair[0].strip_edges()):
			return false
		if not simple.search(pair[1].strip_edges()):
			return false
	return section
