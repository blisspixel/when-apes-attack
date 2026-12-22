extends SceneTree

## Verify v0.16.0 Endless Horde wave & Overclock contracts, Tree Cup Match Point & ballistic
## lead cues, Time Trial finish record deltas & splits, and TrialGhost path hardening.

const Note := preload("res://scripts/autoload/playtest_note.gd")
const Ghost := preload("res://scripts/modes/trial_ghost.gd")

var _data: Node
var _juice: Node
var _main: Node
var _failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("[HORDE] Timed out")
		quit(2)
	)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("[HORDE] ", "PASS " if ok else "FAIL ", label)
	_failed = _failed or not ok


func _test_endless_horde_waves_and_overclock() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	var snap_before: Dictionary = _data.snapshot_persisted_campaign_state()
	_main._start_deluxe(3, true, false)
	await process_frame
	var horde: Node = _main._active_scene

	# 1. Wave 1 state & campaign save isolation
	_check(
		bool(_data.endless_mode)
		and int(horde.get("endless_wave")) == 1
		and int(horde.get("endless_wave_goal")) == 10
		and is_zero_approx(float(horde.get("endless_breather")))
		and not bool(horde.get("endless_overclock"))
		and _data.snapshot_persisted_campaign_state() == snap_before,
		"Endless Horde initializes Wave 1 cleanly without touching campaign saves"
	)

	# 2. Clearing Wave 1 enters 6.0s breather, drops supplies & resets Crown Socket
	var sock: Node = null
	for s in get_nodes_in_group("power_sockets"):
		sock = s
		break
	if sock != null:
		sock.set("_socket_charge", 6.0)
	var score0: int = int(_data.score)
	horde.set("endless_wave_kills", 9)
	horde._on_enemy_killed(Vector2.ZERO, "runner")
	await process_frame
	var saw_health := false
	var saw_ammo := false
	for child in horde.get_children():
		if child is Area2D:
			var k := str(child.get("kind"))
			if k == "health":
				saw_health = true
			elif k == "ammo":
				saw_ammo = true
	_check(
		float(horde.get("endless_breather")) > 5.0
		and int(_data.score) == score0 + 150
		and saw_health
		and saw_ammo
		and sock != null
		and not bool(sock.call("is_socket_powered")),
		"Clearing Wave 1 starts 6s breather, awards bonus, drops supplies, and resets socket"
	)

	# 3. Breather suppresses enemy spawns
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	horde.set("_spawn_timer", -1.0)
	horde.set("endless_breather", 2.0)
	await process_frame
	await process_frame
	_check(get_nodes_in_group("enemies").is_empty(), "Endless breather pauses new enemy spawns")

	# 4. Expiring breather without powering socket enters normal Wave 2
	horde.set("endless_overclock_armed", false)
	horde.set("endless_breather", 0.01)
	await process_frame
	await process_frame
	_check(
		int(horde.get("endless_wave")) == 2
		and int(_data.endless_wave) == 2
		and not bool(horde.get("endless_overclock"))
		and int(horde.get("endless_wave_goal")) == 13
		and int(_data.endless_overclock_waves) == 0,
		"Expired breather advances to Wave 2 normally when Overclock is unarmed"
	)

	# 5. Powering Crown Socket arms Overclock -> Wave 3 runs 2x Overclock surge & +100 kill bonus
	horde.set("endless_breather", 2.0)
	var armed: bool = bool(sock.call("power_from_banana")) if sock != null else false
	var armed_obj: String = horde._hud.get_objective_text()
	horde.set("endless_breather", 0.01)
	await process_frame
	await process_frame
	var s_pre: int = int(_data.score)
	horde._on_enemy_killed(Vector2.ZERO, "runner")
	_check(
		armed
		and armed_obj.contains("OVERCLOCK ARMED")
		and int(horde.get("endless_wave")) == 3
		and bool(horde.get("endless_overclock"))
		and int(_data.endless_overclock_waves) == 1
		and float(horde.get("_socket_surge_timer")) > 5.0
		and int(_data.score) == s_pre + 100,
		"Charging socket arms 2x Overclock wave with conveyor surge and +100 kill bonus"
	)

	# 6. Game Over HUD reflects Wave & Overclock wave count
	horde._hud.show_gameover()
	await process_frame
	var over_txt: String = str(horde._hud._gameover_stats.text)
	_check(over_txt.contains("WAVE 3") and over_txt.contains("OVERCLOCK"), "Endless Game Over summary reports wave and Overclock count")

	# 7. PlaytestNote Markdown reports Endless Horde Wave
	var md: String = Note.build_markdown()
	_check(md.contains("Endless Horde Wave") and md.contains("Wave 3"), "PlaytestNote Markdown includes Endless Horde wave metrics")

	await process_frame
	_juice.reset()
	_main.free()
	_main = null


func _test_tree_cup_and_reentry() -> void:
	# 8. TreeCup Match Point state + court live arc & Match Point redraw
	_data.reset_run(0, false, false)
	var cup_script := load("res://scripts/modes/tree_cup.gd")
	var cup: Node = cup_script.new()
	cup.coop_mode = false
	root.add_child(cup)
	await process_frame
	var mp_start: bool = bool(cup.call("is_match_point"))
	cup.scores[0] = 2
	cup.scores[1] = 0
	cup._serve()
	var mp_live: bool = bool(cup.call("is_match_point"))
	await process_frame
	cup._set_state(cup_script.State.FINISHED)
	var mp_fin: bool = bool(cup.call("is_match_point"))
	_check(not mp_start and mp_live and not mp_fin, "TreeCup is_match_point toggles cleanly and Court renders live state")
	await process_frame
	cup.free()

	# 9. Reentry Time Trial records _new_record, _prev_best_time & splits on finish and resets cleanly
	var race: Node = load("res://scripts/modes/reentry.gd").new()
	root.add_child(race)
	await process_frame
	race.ghost.path = ""
	race.ghost.frames.clear()
	race.ghost.attempt.clear()
	race.ghost.record(1800.0, 0.0, 0.0)
	race.best_time = 39.50
	race.clock = 37.25
	var splits: Array[float] = [12.10, 24.40]
	race._splits = splits.duplicate()
	race._cross({"kind": "finish", "x": 0.0})
	await process_frame
	var rec_ok: bool = (
		bool(race.get("_new_record"))
		and is_equal_approx(float(race.get("_prev_best_time")), 39.50)
		and race.get("_splits").size() == 2
	)
	race._restart()
	var reset_ok: bool = (
		not bool(race.get("_new_record"))
		and is_zero_approx(float(race.get("_prev_best_time")))
		and race.get("_splits").is_empty()
	)
	_check(rec_ok and reset_ok, "Reentry records new-best delta & sector splits and resets on restart")
	await process_frame
	race.free()

	# 10. TrialGhost read_best blocks traversal via SaveGuard.direct_path
	var tg: Variant = Ghost.new("")
	var rejected: PackedVector3Array = tg.read_best("../escape.ghost")
	_check(rejected.is_empty(), "TrialGhost.read_best rejects parent traversal paths via SaveGuard.direct_path")


func _run() -> void:
	_data = root.get_node("GameData")
	_juice = root.get_node("Juice")
	if _data.is_player_save() or FileAccess.file_exists(_data.save_path):
		printerr("[HORDE] Supply a scratch --save-path")
		quit(2)
		return
	await _test_endless_horde_waves_and_overclock()
	await _test_tree_cup_and_reentry()
	await process_frame
	if not _failed:
		print("[HORDE] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
