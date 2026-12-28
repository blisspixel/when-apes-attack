extends RefCounted

## Explicit, offline Markdown receipts. Only the blank form can open in a browser.

const Guard := preload("res://scripts/autoload/save_guard.gd")
const ISSUE_FORM_BASE := "https://github.com/blisspixel/when-apes-attack/issues/new"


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
	var rank := ""
	if gd != null and elapsed > 0.0:
		rank = gd.compute_act_rank(elapsed, parries, close_calls, sockets, assists)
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
	return "\n\n".join(preview_pages()) + "\n"


static func preview_pages() -> PackedStringArray:
	var gd := _root_node("GameData")
	var info := session_summary()
	var pages := PackedStringArray()
	pages.append("\n".join([
		"# When Apes Attack | Local playtest note",
		"- Build %s" % info.version,
		"- %s / %s" % [info.os, info.window],
		"- %s" % info.seats,
	]))
	pages.append("\n".join([
		"## Controls and accessibility",
		"- Stick profile %s (move %.2f, aim %.2f)" % [
			info.profile_name, info.move_dz, info.aim_dz
		],
		"- Hover P1 %s / P2 %s" % [_hover_label(gd, 0), _hover_label(gd, 1)],
		"- Reduced motion %s / flashes %s / hitstop %s / shake %.0f%%" % [
			"on" if gd.controls.reduced else "off", "on" if gd.hit_flash else "off",
			"on" if gd.hitstop_enabled else "off", gd.shake_intensity * 100.0,
		],
		"- Audio %s / music %.0f%% / effects %.0f%%" % [
			gd.audio_pack, gd.music_volume * 100.0, gd.sfx_volume * 100.0,
		],
	]))
	if info.elapsed > 0 or info.endless_mode:
		var act := PackedStringArray([
			"## Act counters | %s" % info.mode,
			"- %s | %s" % [info.stage_code, info.stage_name],
		])
		if info.elapsed > 0:
			act.append("- Elapsed %.1f s / computed rank **%s**" % [info.elapsed, info.rank])
		if info.endless_mode:
			act.append("- Endless Horde Wave %d (%d Overclock)" % [
				info.endless_wave, info.endless_overclock_waves
			])
		act.append("- Banana parries %d / close calls %d" % [info.parries, info.close_calls])
		act.append("- Crown Power Sockets %d / team assists %d" % [info.sockets, info.assists])
		pages.append("\n".join(act))
	var bench: Dictionary = gd.last_benchmark
	if not bench.is_empty():
		pages.append("\n".join([
			"## Latest Benchmark",
			"- %.1f FPS / p99 %.2f ms" % [bench.get("fps", 0.0), bench.get("p99_ms", 0.0)],
			"- Late frames (>16.67 ms) %d of %d" % [bench.get("late", 0), bench.get("frames", 0)],
			"- %s" % str(bench.get("verdict", "Unknown")),
		]))
	pages.append("\n".join([
		"## Player observations (leave blank if unobserved)",
		"- Mode, route and first miss or stuck moment",
		"- Finished without help? Could explain the shortcut?",
		"- Chose another run?",
		"- Did the pair divide jobs? Did they swap roles?",
		"- Controls, legibility and sound",
	]))
	for i in pages.size():
		pages[i] = _redact_home_paths(pages[i])
	return pages


static func copy_to_clipboard(note: String) -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		return false
	DisplayServer.clipboard_set(note)
	return true


static func blank_issue_url() -> String:
	return ISSUE_FORM_BASE + "?template=playtest.yml"


static func default_export_path(directory := notes_dir_path()) -> String:
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	return _next_note_path(directory.path_join("session_%s" % stamp))


static func _next_note_path(stem: String) -> String:
	# Two button presses can share a timestamp. Bound retries if the folder is full.
	for index in range(1, 101):
		var path := stem + ("" if index == 1 else "_%d" % index) + ".md"
		if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".tmp"):
			return path
	return ""


static func existing_folder(directory: String) -> String:
	if not Guard.direct_path(directory):
		return ""
	var path := ProjectSettings.globalize_path(directory)
	return path if DirAccess.dir_exists_absolute(path) else ""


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


static func _prepare_note(path: String) -> String:
	if not Guard.direct_path(path) or not Guard.direct_path(path + ".tmp"):
		return "Unsafe or invalid path"
	if _is_reserved_save_target(path) or _is_reserved_save_target(path + ".tmp"):
		return "Refused to overwrite campaign or replay save files"
	for candidate in [path, path + ".tmp"]:
		if FileAccess.file_exists(candidate) or DirAccess.dir_exists_absolute(candidate):
			return "A note or pending file already exists at this path"
	var base_dir := path.get_base_dir()
	if not base_dir.is_empty():
		if not Guard.direct_path(base_dir):
			return "Unsafe or invalid directory"
		var parent := ProjectSettings.globalize_path(base_dir)
		var created := DirAccess.make_dir_recursive_absolute(parent)
		if created != OK and not DirAccess.dir_exists_absolute(parent):
			return "Could not create notes directory"
	return ""


static func export_to_path(path: String, snapshot := "") -> Dictionary:
	var error := _prepare_note(path)
	if not error.is_empty():
		return {"ok": false, "error": error}
	var pending := path + ".tmp"
	var md := build_markdown() if snapshot.is_empty() else snapshot
	var f := FileAccess.open(pending, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "Could not open file for writing"}
	f.store_string(md)
	f.flush()
	var write_err := f.get_error()
	f.close()
	if write_err != OK or FileAccess.get_file_as_string(pending) != md:
		DirAccess.remove_absolute(pending)
		return {"ok": false, "error": "Could not verify written note"}
	if (
		not Guard.direct_path(path) or FileAccess.file_exists(path)
		or DirAccess.dir_exists_absolute(path) or DirAccess.rename_absolute(pending, path) != OK
	):
		DirAccess.remove_absolute(pending)
		return {"ok": false, "error": "Could not finalize note file"}
	return {
		"ok": true,
		"path": path,
		"filename": path.get_file(),
		"bytes": md.to_utf8_buffer().size(),
	}
