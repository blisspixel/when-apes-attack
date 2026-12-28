extends SceneTree
## Exercise the real Controls panel. All desktop actions end at in-memory test doubles.

const Note := preload("res://scripts/autoload/playtest_note.gd")
const Audit := preload("res://scripts/ui/hud_layout_audit.gd")
const FORM := "https://github.com/blisspixel/when-apes-attack/issues/new?template=playtest.yml"
const PAD := 4

var data: Node
var seats: Node
var main: Node
var failed := false
var copies := PackedStringArray()
var opened := PackedStringArray()
var directory: String
var allow_copy := false
var allow_open := false


func _initialize() -> void:
	_run.call_deferred()
	create_timer(60, true, false, true).timeout.connect(func(): quit(2))


func _check(ok: bool, label: String) -> void:
	print("[FEEDBACK] ", "PASS " if ok else "FAIL ", label)
	failed = failed or not ok


func _event(code: int, down: bool, device := -1) -> void:
	if device < 0:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = down
		Input.parse_input_event(key)
	else:
		var button := InputEventJoypadButton.new()
		button.device = device
		button.button_index = code
		button.pressed = down
		Input.parse_input_event(button)
	Input.flush_buffered_events()


func _tap(code: int, device := -1) -> void:
	_event(code, true, device)
	await process_frame
	_event(code, false, device)
	for frame in 3:
		await process_frame


func _focused(id: String) -> bool:
	var owner := root.gui_get_focus_owner()
	return owner and owner.is_visible_in_tree() and owner.name == id


func _choose(id: String) -> bool:
	for step in 12:
		if _focused(id):
			await _tap(KEY_ENTER)
			return true
		await _tap(KEY_DOWN)
	_check(false, "Reach " + id)
	return false


func _copy(note: String) -> bool:
	if allow_copy:
		copies.append(note)
	return allow_copy


func _open(target: String) -> int:
	opened.append(target)
	return OK if allow_open else FAILED


func _detail() -> String:
	return root.gui_get_focus_owner().get_node("Detail").text


func _read_pages(count: int) -> String:
	var panel: Control = main._sub_panel
	var preview := panel.find_child("NotePreview", true, false) as Label
	var first := preview.text
	var pages := PackedStringArray()
	var fits := true
	for i in count:
		var audit := Audit.audit_compact_readability(panel)
		fits = (
			fits and audit.ok and preview.get_visible_line_count() == preview.get_line_count()
			and preview.get_global_rect().end.y < root.gui_get_focus_owner().global_position.y
			and _detail().ends_with("%d / %d" % [i + 1, count])
		)
		pages.append(preview.text)
		if i % 2:
			await _tap(JOY_BUTTON_A, PAD)
		else:
			await _tap(KEY_ENTER)
	_check(fits and preview.text == first, "All preview pages fit, advance and wrap")
	return "\n\n".join(pages) + "\n"


func _empty_session() -> void:
	var fresh := await _read_pages(3)
	_check(
		not fresh.contains("computed rank") and not fresh.contains("Act counters")
		and not fresh.contains("Benchmark") and fresh.contains("Player observations"),
		"Unplayed profile reports no rank, act or benchmark"
	)
	await _choose("OpenNotesDirBtn")
	_check(
		_detail() == "Save a note first" and opened.is_empty()
		and not DirAccess.dir_exists_absolute(directory),
		"Looking for an absent folder does not create it"
	)
	await _choose("CopyNoteBtn")
	_check(
		_detail() == "Clipboard unavailable" and copies.is_empty(),
		"Unavailable clipboard reports failure"
	)
	await _choose("BlankFeedbackBtn")
	_check(
		opened == PackedStringArray([FORM]) and _detail() == "Could not open",
		"Only a blank form request can reach the browser adapter"
	)
	await _tap(KEY_ESCAPE)
	_check(
		_focused("PlaytestNoteBtn") and not FileAccess.file_exists(data.save_path),
		"Escape returns focus with no save"
	)


func _profile_hashes() -> PackedStringArray:
	var hashes := PackedStringArray()
	for suffix in ["", ".bak", ".ghost"]:
		hashes.append(FileAccess.get_sha256(data.save_path + suffix))
	return hashes


func _session() -> void:
	data.reset_run(1)
	data.save_campaign_checkpoint()
	data.score = 800
	data.save_campaign_checkpoint()
	var ghost = load("res://scripts/modes/trial_ghost.gd").new(data.save_path + ".ghost")
	for metre in range(1, 1801):
		ghost.record(metre, 0, 0)
	if not ghost.promote() or not data.has_resumable_checkpoint():
		_check(false, "Need a real scratch checkpoint and trial ghost")
		return
	var hashes := _profile_hashes()
	if "" in hashes or hashes[0] == hashes[1]:
		_check(false, "Need distinct, readable checkpoint, backup and ghost files")
		return
	data.reset_run(0, true, true)
	data.act_elapsed = 42.25
	data.act_parries = 4
	data.act_sockets = 2
	data.endless_wave = 3
	data.controls.toggle[1] = true
	data.last_benchmark = {
		"fps": 60.0, "p99_ms": 16.4, "frames": 1800, "late": 0, "verdict": "60 Hz TARGET MET"
	}
	seats.assign_seat_device(1, 7, true)
	var before := Note.build_markdown()
	await _tap(JOY_BUTTON_A, PAD)
	_check(_focused("ReviewNoteBtn"), "P1 can open the preview without writing a note")
	var shown := await _read_pages(5)
	_check(
		not DirAccess.dir_exists_absolute(directory) and shown == before
		and shown.contains("P2 Controller") and shown.contains("P2 Tap")
		and shown.contains("computed rank **S**") and shown.contains("Endless Horde Wave 3")
		and shown.contains("Latest Benchmark") and not shown.contains("PAD #")
		and not shown.contains(directory) and not shown.contains("https://"),
		"Local preview shows selected input, act and benchmark fields without identifiers"
	)
	seats.unassign_seat(1)
	data.last_benchmark = {}
	allow_copy = true
	await _choose("CopyNoteBtn")
	_check(
		copies == PackedStringArray([shown]) and shown != Note.build_markdown()
		and not DirAccess.dir_exists_absolute(directory),
		"Copy preserves the preview after state changes without writing a file"
	)
	await _choose("SaveNoteBtn")
	var filename := _detail().trim_prefix("Saved ")
	var file := directory.path_join(filename)
	_check(
		filename == filename.get_file() and filename.begins_with("session_")
		and filename.ends_with(".md") and FileAccess.get_file_as_string(file) == shown
		and not FileAccess.file_exists(file + ".tmp"),
		"Save writes exactly the preview and shows only the filename"
	)
	await _tap(KEY_ENTER)
	_check(
		DirAccess.get_files_at(directory).size() == 2
		and FileAccess.get_file_as_string(file) == shown
		and _detail() != "Saved " + filename,
		"Saving again preserves both local notes"
	)
	allow_open = true
	await _choose("OpenNotesDirBtn")
	_check(
		opened[-1] == directory and _detail() == "Opened folder",
		"Folder action targets the existing local directory"
	)
	await _choose("BlankFeedbackBtn")
	_check(
		opened == PackedStringArray([FORM, directory, FORM])
		and copies.size() == 1 and _detail() == "Opened browser",
		"Form target stays constant across sessions with no implicit copy"
	)
	await _choose("NoteBackBtn")
	_check(_focused("PlaytestNoteBtn"), "Back returns to the note row")
	await _tap(KEY_ENTER)
	var refreshed := await _read_pages(4)
	_check(
		refreshed == Note.build_markdown() and refreshed.contains("P2 Keyboard")
		and not refreshed.contains("Latest Benchmark"),
		"Reopening refreshes the snapshot"
	)
	await _tap(JOY_BUTTON_B, PAD)
	_check(
		_focused("PlaytestNoteBtn") and _profile_hashes() == hashes
		and not FileAccess.file_exists(data.save_path + ".tmp")
		and not FileAccess.file_exists(data.save_path + ".ghost.tmp")
		and not FileAccess.file_exists(data.save_path + ".depot"),
		"Controller back and note actions preserve the checkpoint and replay slots"
	)


func _blocked_paths() -> void:
	var protected := true
	for suffix in ["", ".bak", ".tmp", ".ghost", ".ghost.tmp", ".depot", ".depot.tmp"]:
		if Note.export_to_path(data.save_path + suffix).ok:
			protected = false
	_check(protected, "All checkpoint, replay and pending paths reject note writes")
	var invalid := directory.path_join("../invalid.md")
	_check(
		Note.existing_folder(directory.path_join("..")).is_empty()
		and not Note.export_to_path(invalid).ok,
		"Folder and file actions refuse traversal"
	)
	var safe := false
	if OS.get_name() == "Windows":
		var reserved := directory.path_join("CON.md")
		safe = Note.existing_folder(reserved).is_empty() and not Note.export_to_path(reserved).ok
	else:
		var link := directory.path_join("linked")
		var dir := DirAccess.open(directory)
		if dir.create_link(directory, link) == OK:
			safe = (
				Note.existing_folder(link).is_empty()
				and not Note.export_to_path(link.path_join("refused.md")).ok
				and not FileAccess.file_exists(directory.path_join("refused.md"))
			)
			dir.remove(link)
	_check(safe, "Refuse reserved or linked note locations")


func _run() -> void:
	data = root.get_node("GameData")
	seats = root.get_node("SeatInput")
	directory = data.save_path + ".notes"
	if data.is_player_save() or DirAccess.dir_exists_absolute(directory):
		quit(2)
		return
	for suffix in ["", ".bak", ".tmp", ".depot", ".depot.tmp", ".ghost", ".ghost.tmp", ".notes"]:
		var path: String = data.save_path + suffix
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			quit(2)
			return
	main = load("res://scenes/main.tscn").instantiate()
	main._note_directory = directory
	main._note_open = _open
	main._note_copy = _copy
	root.add_child(main)
	await process_frame
	seats.assign_seat_device(0, PAD, true)
	if not await _choose("ControlsBtn") or not await _choose("PlaytestNoteBtn"):
		quit(1)
		return
	_check(_focused("ReviewNoteBtn"), "Title and Controls start with local review")
	await _empty_session()
	if not failed:
		await _session()
	if not failed:
		_blocked_paths()
	if not failed:
		print("[FEEDBACK] ALL CHECKS PASSED")
	quit(1 if failed else 0)
