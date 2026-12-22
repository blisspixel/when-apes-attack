extends RefCounted

## Opt-in local playtest session Markdown receipt exporter (Issue #22).
## Stays 100% offline, avoids exposing OS user home directories or secrets,
## and never mutates campaign saves, Continue checkpoints, or Original Mode.

const Guard := preload("res://scripts/autoload/save_guard.gd")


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


static func build_markdown() -> String:
	var gd := _root_node("GameData")
	var si := _root_node("SeatInput")
	var version := str(ProjectSettings.get_setting("application/config/version", "dev"))
	var sz := DisplayServer.window_get_size()
	var profile_idx := clampi(int(gd.get("stick_profile")) if gd else 1, 0, 2)
	var profile_names: Array[String] = ["Small", "Standard", "Large"]
	var profile_name: String = profile_names[profile_idx]
	var move_zones: Array = [0.12, 0.22, 0.35]
	var aim_zones: Array = [0.2, 0.35, 0.48]
	var move_dz: float = float(move_zones[profile_idx])
	var aim_dz: float = float(aim_zones[profile_idx])
	var st: Dictionary = gd.call("get_current_stage") if gd != null else {}
	var elapsed := float(gd.get("act_elapsed")) if gd else 0.0
	var parries := int(gd.get("act_parries")) if gd else 0
	var close_calls := int(gd.get("act_close_calls")) if gd else 0
	var sockets := int(gd.get("act_sockets")) if gd else 0
	var assists := int(gd.get("act_team_assists")) if gd else 0
	var rank: String = str(gd.call("compute_act_rank", elapsed, parries, close_calls, sockets, assists)) if gd != null else "C"
	var pads := Input.get_connected_joypads()
	var ctrls: Variant = gd.get("controls") if gd else null
	var owner_summary := str(si.call("get_ownership_summary")) if si else "P1: KEYBOARD"
	var lines: Array[String] = [
		"# When Apes Attack — Local Playtest Session Note",
		"",
		"## System & Input Setup",
		"- **Build version:** `%s`" % version,
		"- **OS / Window:** `%s` / `%s (%dx%d)`" % [OS.get_name(), _window_label(), sz.x, sz.y],
		"- **Mode:** %s" % (_mode_label(gd) if gd else "Campaign"),
		"- **Seat ownership:** `%s` (%d connected controller(s))" % [owner_summary, pads.size()],
		"- **Stick deadzones (`%s`):** move `%.2f`, aim `%.2f`" % [profile_name, move_dz, aim_dz],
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
		"- **Stage:** `%s — %s`" % [str(st.get("code", "ACT 1")), str(st.get("name", "Stage"))],
		"- **Act elapsed:** `%.1f s`" % elapsed,
	]
	if gd != null and bool(gd.get("endless_mode")):
		lines.append("- **Endless Horde Wave:** `Wave %d` (%d Overclock wave(s))" % [int(gd.get("endless_wave")), int(gd.get("endless_overclock_waves"))])
	lines.append_array([
		"- **Banana Parries:** `%d`" % parries,
		"- **Close Calls:** `%d`" % close_calls,
		"- **Crown Power Sockets:** `%d`" % sockets,
		"- **Team Assists (Revive / Team Heal):** `%d`" % assists,
		"- **Computed Act Rank:** **`%s`**" % rank,
		"",
		"## Field Notes (Human Observation)",
		"- [ ] Route tried & why:",
		"- [ ] First miss or stuck moment (if any):",
		"- [ ] Controls / legibility / sound note (and would you replay?):",
		"",
	])
	return "\n".join(lines)


static func default_export_path() -> String:
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	return "user://playtest_notes/session_%s.md" % stamp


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
	var base_dir := path.get_base_dir()
	if base_dir != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base_dir))
	var md := build_markdown()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "Could not open file for writing"}
	f.store_string(md)
	f.flush()
	f.close()
	return {"ok": true, "path": path, "bytes": md.to_utf8_buffer().size()}
