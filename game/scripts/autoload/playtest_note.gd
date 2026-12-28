extends RefCounted

## Opt-in local playtest session Markdown receipt exporter & GitHub Issue Form URL builder
## (Issues #22, #29). A prefilled URL shares the session when opened.
## Saving, copying and constructing either URL make no network requests.

const Guard := preload("res://scripts/autoload/save_guard.gd")
const ISSUE_FORM_BASE := "https://github.com/blisspixel/when-apes-attack/issues/new"
const MAX_ISSUE_URL_LEN := 6000


static func _root_node(node_name: String) -> Node:
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root.get_node_or_null(node_name) if ml != null else null


static func _mode_label(gd: Node) -> String:
	if bool(gd.get("endless_mode")):
		return "Endless Horde"
	if bool(gd.get("practice_mode")):
		return "Stage Practice"
	return "Campaign (2P Co-Op)" if bool(gd.get("coop_mode")) else "Campaign (1P Solo)"


static func _window_label() -> String:
	var mode := DisplayServer.window_get_mode()
	if (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	):
		return "Fullscreen"
	return "Windowed"


static func _hover_label(gd: Node, seat: int) -> String:
	var ctrls: Variant = gd.get("controls")
	if ctrls != null and seat < ctrls.toggle.size():
		return "Tap on / tap off" if bool(ctrls.toggle[seat]) else "Hold"
	return "Hold"


static func _redact_home_paths(text: String) -> String:
	var out := text
	for env_name in ["HOME", "USERPROFILE"]:
		var val := OS.get_environment(env_name).strip_edges()
		if val.length() >= 4:
			out = out.replace(val, "<home>")
			out = out.replace(val.replace("\\", "/"), "<home>")
	return out


static func notes_dir_path() -> String:
	return "user://playtest_notes"


static func session_summary() -> Dictionary:
	var gd := _root_node("GameData")
	var si := _root_node("SeatInput")
	var version := str(ProjectSettings.get_setting("application/config/version", "dev"))
	var sz := DisplayServer.window_get_size()
	var move_zones := Array(si.get("MOVE_ZONES")) if si else []
	var aim_zones := Array(si.get("AIM_ZONES")) if si else []
	var max_prof := maxi(0, move_zones.size() - 1)
	var profile_idx := clampi(int(gd.get("stick_profile")) if gd else 1, 0, max_prof)
	var profile_names: Array[String] = ["Small", "Standard", "Large"]
	var profile_name: String = profile_names[clampi(profile_idx, 0, profile_names.size() - 1)]
	var move_dz: float = float(move_zones[profile_idx]) if profile_idx < move_zones.size() else 0.0
	var aim_dz: float = float(aim_zones[profile_idx]) if profile_idx < aim_zones.size() else 0.0
	var st: Dictionary = gd.call("get_current_stage") if gd != null else {}
	var elapsed := float(gd.get("act_elapsed")) if gd else 0.0
	var parries := int(gd.get("act_parries")) if gd else 0
	var close_calls := int(gd.get("act_close_calls")) if gd else 0
	var sockets := int(gd.get("act_sockets")) if gd else 0
	var assists := int(gd.get("act_team_assists")) if gd else 0
	var rank: String = str(gd.call("compute_act_rank", elapsed, parries, close_calls, sockets, assists)) if gd != null else "C"
	var pads := Input.get_connected_joypads()
	var owners := PackedStringArray()
	for seat in 2:
		var pad: bool = si != null and si.call("is_seat_using_gamepad", seat)
		owners.append("P%d %s" % [seat + 1, "Controller" if pad else "Keyboard"])
	return {
		"version": version,
		"os": OS.get_name(),
		"window": "%s (%dx%d)" % [_window_label(), sz.x, sz.y],
		"mode": _mode_label(gd) if gd else "Campaign",
		"seats": "%s (%d connected controller(s))" % [" / ".join(owners), pads.size()],
		"profile_name": profile_name,
		"move_dz": move_dz,
		"aim_dz": aim_dz,
		"stage_code": str(st.get("code", "ACT 1")),
		"stage_name": str(st.get("name", "Stage")),
		"elapsed": elapsed,
		"parries": parries,
		"close_calls": close_calls,
		"sockets": sockets,
		"assists": assists,
		"rank": rank,
		"endless_mode": bool(gd.get("endless_mode")) if gd else false,
		"endless_wave": int(gd.get("endless_wave")) if gd else 1,
		"endless_overclock_waves": int(gd.get("endless_overclock_waves")) if gd else 0,
	}


static func build_markdown() -> String:
	var gd := _root_node("GameData")
	var info := session_summary()
	var ctrls: Variant = gd.get("controls") if gd else null
	var lines: Array[String] = [
		"# When Apes Attack — Local Playtest Session Note",
		"",
		"## System & Input Setup",
		"- **Build version:** `%s`" % str(info["version"]),
		"- **OS / Window:** `%s` / `%s`" % [str(info["os"]), str(info["window"])],
		"- **Mode:** %s" % str(info["mode"]),
		"- **Seat ownership:** `%s`" % str(info["seats"]),
		"- **Stick deadzones (`%s`):** move `%.2f`, aim `%.2f`" % [
			str(info["profile_name"]), float(info["move_dz"]), float(info["aim_dz"])
		],
		"- **Hover mode:** P1 `%s`, P2 `%s`" % [_hover_label(gd, 0) if gd else "Hold", _hover_label(gd, 1) if gd else "Hold"],
		"- **Accessibility & audio:** Reduced motion `%s`, Hit flashes `%s`, Screen shake `%.0f%%`, Hitstop `%s`, Audio style `%s`, Music `%.0f%%`, SFX `%.0f%%`" % [
			"On" if (ctrls != null and bool(ctrls.reduced)) else "Off",
			"On" if (gd == null or bool(gd.get("hit_flash"))) else "Off",
			float(gd.get("shake_intensity")) * 100.0 if gd else 100.0,
			"On" if (gd == null or bool(gd.get("hitstop_enabled"))) else "Off",
			str(gd.get("audio_pack")) if gd else "deluxe",
			float(gd.get("music_volume")) * 100.0 if gd else 80.0,
			float(gd.get("sfx_volume")) * 100.0 if gd else 100.0,
		],
		"",
		"## Latest Act Scorecard",
		"- **Stage:** `%s — %s`" % [str(info["stage_code"]), str(info["stage_name"])],
		"- **Act elapsed:** `%.1f s`" % float(info["elapsed"]),
	]
	if bool(info["endless_mode"]):
		lines.append("- **Endless Horde Wave:** `Wave %d` (%d Overclock wave(s))" % [
			int(info["endless_wave"]), int(info["endless_overclock_waves"])
		])
	lines.append_array([
		"- **Banana Parries:** `%d`" % int(info["parries"]),
		"- **Close Calls:** `%d`" % int(info["close_calls"]),
		"- **Crown Power Sockets:** `%d`" % int(info["sockets"]),
		"- **Team Assists (Revive / Team Heal):** `%d`" % int(info["assists"]),
		"- **Computed Act Rank:** **`%s`**" % str(info["rank"]),
	])
	var bench: Variant = gd.get("last_benchmark") if gd else null
	if bench is Dictionary and not (bench as Dictionary).is_empty():
		var bd := bench as Dictionary
		lines.append_array([
			"",
			"## Latest Benchmark",
			"- **FPS / p99:** `%.1f FPS` / `%.2f ms`" % [float(bd.get("fps", 0.0)), float(bd.get("p99_ms", 0.0))],
			"- **Late frames (>16.67 ms) / Total:** `%d` / `%d`" % [int(bd.get("late", 0)), int(bd.get("frames", 0))],
			"- **Verdict:** `%s`" % str(bd.get("verdict", "UNKNOWN")),
		])
	lines.append_array([
		"",
		"## Field Notes (Human Observation)",
		"- [ ] Route tried & why:",
		"- [ ] First miss or stuck moment (if any):",
		"- [ ] Controls / legibility / sound note (and would you replay?):",
		"",
	])
	return _redact_home_paths("\n".join(lines))


static func _encode_query(params: Array[Array]) -> String:
	var parts: Array[String] = []
	for pair in params:
		parts.append("%s=%s" % [str(pair[0]).uri_encode(), str(pair[1]).uri_encode()])
	return "&".join(parts)


static func blank_issue_url() -> String:
	return ISSUE_FORM_BASE + "?template=playtest.yml"


static func build_issue_url(md: String = "") -> String:
	var info := session_summary()
	var note := _redact_home_paths(build_markdown() if md.is_empty() else md)
	# Never include `labels=` in the query string: GitHub returns 404 for visitors without triage rights.
	var base_params: Array[Array] = [
		["template", "playtest.yml"],
		["title", "Playtest: v%s (%s)" % [str(info["version"]), str(info["mode"])]],
		["build", str(info["version"])],
		["os", "%s / %s" % [str(info["os"]), str(info["window"])]],
		["mode", str(info["mode"])],
		["seats", str(info["seats"])],
		["rank", str(info["rank"])],
	]
	var prefix := ISSUE_FORM_BASE + "?" + _encode_query(base_params) + "&session_note="
	var budget := maxi(0, MAX_ISSUE_URL_LEN - prefix.length())
	var encoded_note := note.uri_encode()
	if encoded_note.length() > budget:
		var trimmed := note
		while trimmed.length() > 0 and trimmed.uri_encode().length() > maxi(0, budget - 24):
			trimmed = trimmed.left(maxi(0, trimmed.length() - 64))
		encoded_note = (trimmed + "\n...(truncated)").uri_encode()
	return prefix + encoded_note


static func default_export_path() -> String:
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	return _next_note_path(notes_dir_path().path_join("session_%s" % stamp))


static func _next_note_path(stem: String) -> String:
	# Two button presses can share a timestamp. Bound retries if the folder is full.
	for index in range(1, 101):
		var path := stem + ("" if index == 1 else "_%d" % index) + ".md"
		if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".tmp"):
			return path
	return ""


static func open_notes_folder() -> bool:
	var dir_path := notes_dir_path()
	if not Guard.direct_path(dir_path):
		return false
	var abs_dir := ProjectSettings.globalize_path(dir_path)
	var err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if err != OK and not DirAccess.dir_exists_absolute(abs_dir):
		return false
	return OS.shell_open(abs_dir) == OK


static func _is_reserved_save_target(path: String) -> bool:
	var gd := _root_node("GameData")
	if gd == null:
		return false
	var target := Guard.canonical(path)
	var save_base := Guard.canonical(str(gd.get("save_path")))
	for suffix in ["", ".bak", ".tmp", ".ghost", ".ghost.tmp", ".depot", ".depot.tmp"]:
		if target == save_base + suffix:
			return true
	return false


static func export_to_path(path: String) -> Dictionary:
	if not Guard.direct_path(path):
		return {"ok": false, "error": "Unsafe or invalid path"}
	if _is_reserved_save_target(path):
		return {"ok": false, "error": "Refused to overwrite campaign or replay save files"}
	if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
		return {"ok": false, "error": "A note already exists at this path"}
	var base_dir := path.get_base_dir()
	if base_dir != "":
		if not Guard.direct_path(base_dir):
			return {"ok": false, "error": "Unsafe or invalid directory"}
		var abs_dir := ProjectSettings.globalize_path(base_dir)
		var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
		if mk_err != OK and not DirAccess.dir_exists_absolute(abs_dir):
			return {"ok": false, "error": "Could not create notes directory"}
	var pending := path + ".tmp"
	if not Guard.direct_path(pending) or FileAccess.file_exists(pending) or DirAccess.dir_exists_absolute(pending):
		return {"ok": false, "error": "Could not stage temporary note file"}
	var md := build_markdown()
	var f := FileAccess.open(pending, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "Could not open file for writing"}
	f.store_string(md)
	var write_err := f.get_error()
	f.flush()
	f.close()
	if write_err != OK or FileAccess.get_file_as_string(pending) != md:
		DirAccess.remove_absolute(pending)
		return {"ok": false, "error": "Could not verify written note"}
	if FileAccess.file_exists(path) or DirAccess.rename_absolute(pending, path) != OK:
		DirAccess.remove_absolute(pending)
		return {"ok": false, "error": "Could not finalize note file"}
	return {
		"ok": true,
		"path": path,
		"filename": path.get_file(),
		"bytes": md.to_utf8_buffer().size(),
	}
