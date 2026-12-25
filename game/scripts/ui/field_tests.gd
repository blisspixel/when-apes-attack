extends RefCounted

const Menu := preload("res://scripts/ui/menu_style.gd")
const Depot := preload("res://scripts/modes/depot.gd")
const Relay := preload("res://scripts/modes/special_delivery.gd")
const LOOKOUT := "res://lookout.html"


static func lookout(main: Node) -> void:
	var box: VBoxContainer = main._page("Lookout 3D", 630)
	main._back_action = main._open_arcade.bind("LookoutBtn")
	Menu.label(box, "Visit six stops on Simia-9. Collect five 3D souvenirs.", 17)
	Menu.label(box, "Play Freight Watch for 45 seconds to win the crown.", 17)
	Menu.label(box, "Offline in your browser. Use keys, touch or optional video.", 17)
	var note := Menu.label(box, "", 15, Menu.GOLD)
	var play := Menu.option(box, "LaunchBtn", "Open in browser", launch.bind(note))
	Menu.column([play, Menu.option(box, "BackBtn", "Back", main._close_sub_panel)])


static func local_page() -> String:
	var page := FileAccess.get_file_as_bytes(LOOKOUT)
	if page.is_empty():
		return ""
	var path := ProjectSettings.globalize_path("user://lookout-3d.html")
	var pending := path + ".tmp"
	if not GameData.Guard.direct_path(path) or not GameData.Guard.prepare_temp(pending):
		return ""
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if not file:
		return ""
	file.store_buffer(page)
	var write_err := file.get_error()
	file.flush()
	file.close()
	if write_err != OK or FileAccess.get_file_as_bytes(pending) != page:
		DirAccess.remove_absolute(pending)
		return ""
	if DirAccess.rename_absolute(pending, path) != OK:
		DirAccess.remove_absolute(pending)
		return ""
	return path


static func launch(note: Label) -> void:
	if OS.has_feature("web"):
		if OS.shell_open("./lookout.html") != OK:
			note.text = "Could not open Lookout. Allow pop-ups or open ./lookout.html."
		else:
			note.text = "Lookout opened in a new tab. Close it when you finish."
		return
	var path := local_page()
	if path.is_empty() or OS.shell_open(path) != OK:
		note.text = "Could not open Lookout. Check the default browser."
	else:
		note.text = "Lookout opened. Close the browser tab when you finish."


static func trials(main: Node) -> void:
	var box: VBoxContainer = main._page("Field trials", 560)
	box.add_theme_constant_override("separation", 4)
	main._back_action = main._open_arcade.bind("TrialsBtn")
	var choices := []
	Menu.label(box, "ACT 1   /   Steal the ring back and free Dot", 17, Menu.NOTE)
	for pair in [false, true]:
		var start := chase.bind(main, pair)
		if pair:
			start = main._choose_coop_seat.bind(start)
		var b := Menu.option(box, "ChasePair" if pair else "ChaseSolo", "Truck chase", start)
		Menu.detail(b, "Co-op" if pair else "Solo")
		choices.append(b)
	Menu.label(box, "SPECIAL DELIVERY   /   Three parcels, no points", 17, Menu.NOTE)
	for trial in [Relay.Trial.SWITCH, Relay.Trial.OPEN]:
		var title := "Switch belt" if trial == Relay.Trial.SWITCH else "Open belt"
		for pair in [false, true]:
			var start: Callable = main._start_special_delivery.bind(pair, trial)
			if pair:
				start = main._choose_coop_seat.bind(start)
			var id := "Relay%d%s" % [trial, "Pair" if pair else "Solo"]
			var b := Menu.option(box, id, title, start)
			Menu.detail(b, "Co-op" if pair else "Solo")
			choices.append(b)
	Menu.label(box, "MORE TRIALS", 16, Menu.NOTE)
	var post := Menu.option(box, "PostBtn", "Last Post", post_menu.bind(main))
	Menu.detail(post, "Stamp, lift and escape")
	choices.append(post)
	var sound := Menu.option(box, "CueBtn", "Sound check", cues.bind(main))
	Menu.detail(sound, "Five delivery cues")
	choices.append(sound)
	var bay := Menu.option(box, "BayBtn", "Loading bay", bay_menu.bind(main))
	Menu.detail(bay, "Toy test & handoff")
	choices.append(bay)
	var cup_cmp := Menu.option(box, "CupTrialBtn", "Tree Cup", cup_menu.bind(main))
	Menu.detail(cup_cmp, "Spring vs plain court")
	choices.append(cup_cmp)
	var snapshot := Depot.read()
	if not snapshot.is_empty():
		box.add_theme_constant_override("separation", 2)
		var back := Menu.option(box, "DepotBtn", "Resume Truck chase", depot_menu.bind(main))
		Menu.detail(back, "Silverback   /   %.2f s" % snapshot.clock)
		choices.append(back)
	choices.append(Menu.option(box, "BackBtn", "Back", main._close_sub_panel))
	Menu.column(choices)


static func depot_menu(main: Node) -> void:
	var box: VBoxContainer = main._page("Silverback depot", 580)
	main._back_action = trials.bind(main)
	var snapshot := Depot.read()
	var choices := []
	if snapshot.is_empty():
		Menu.label(box, "This checkpoint is no longer available.", 17)
	else:
		Menu.label(
			box,
			(
				"%.2f seconds   /   %d spills   /   %.1f seconds on the belt"
				% [snapshot.clock, snapshot.spills, snapshot.shortcut]
			),
			17,
			Menu.GOLD
		)
		Menu.label(box, "The lift waits for every rider. Listen for two knocks.", 17)
		for pair in [false, true]:
			var start := chase.bind(main, pair, snapshot)
			if pair:
				start = main._choose_coop_seat.bind(start)
			choices.append(
				Menu.option(
					box, "ResumePair" if pair else "ResumeSolo", "Co-op" if pair else "Solo", start
				)
			)
	choices.append(Menu.option(box, "BackBtn", "Back", main._close_sub_panel))
	Menu.column(choices)


static func bay_menu(main: Node) -> void:
	var box: VBoxContainer = main._page("Loading bay", 610)
	main._back_action = trials.bind(main)
	Menu.label(box, "Pick up, pass with Brake and land parcels without pressure.", 17, Menu.GOLD)
	Menu.label(box, "Compare the sandbox, split handoff line and power-stealing lift.", 16)
	var choices := []
	for trial in [Relay.Trial.TOY, Relay.Trial.HANDOFF, Relay.Trial.STEAL]:
		var title := "Loading bay"
		var tag := "Toy"
		var detail_suffix := " · No clock"
		if trial == Relay.Trial.HANDOFF:
			title = "Handoff line"
			tag = "Handoff"
			detail_suffix = " · 3 parcels"
		elif trial == Relay.Trial.STEAL:
			title = "Power steal"
			tag = "Steal"
			detail_suffix = " · 3 parcels"
		for pair in [false, true]:
			var start: Callable = main._start_special_delivery.bind(pair, trial)
			if pair:
				start = main._choose_coop_seat.bind(start)
			var id := "Bay%s%s" % [tag, "Pair" if pair else "Solo"]
			var option := Menu.option(box, id, title, start)
			Menu.detail(option, ("Co-op" if pair else "Solo") + detail_suffix)
			choices.append(option)
	choices.append(Menu.option(box, "BackBtn", "Back", main._close_sub_panel))
	Menu.column(choices)


static func cup_menu(main: Node) -> void:
	var box: VBoxContainer = main._page("Tree Cup comparison", 610)
	main._back_action = trials.bind(main)
	Menu.label(box, "Keep serves, speed and scoring identical across both courts.", 17, Menu.GOLD)
	Menu.label(box, "Compare rebounding spring saplings against decorative trees.", 16)
	var choices := []
	for decorative in [false, true]:
		var title := "Decorative trees" if decorative else "Spring saplings"
		for versus in [false, true]:
			var start: Callable = main._start_tree_cup.bind(versus, decorative)
			if versus:
				start = main._choose_coop_seat.bind(start)
			var id := "Cup%s%s" % ["Plain" if decorative else "Spring", "Pair" if versus else "Solo"]
			var option := Menu.option(box, id, title, start)
			Menu.detail(option, "Versus" if versus else "Solo")
			choices.append(option)
	choices.append(Menu.option(box, "BackBtn", "Back", main._close_sub_panel))
	Menu.column(choices)


static func post_menu(main: Node) -> void:
	var box: VBoxContainer = main._page("Last Post", 610)
	main._back_action = trials.bind(main)
	Menu.label(box, "The King signed for Fig's bench. Get it back to her.", 18, Menu.GOLD)
	Menu.label(box, "Eight stops. Try the stamp or take the stairs without it.", 16)
	var choices := []
	for stamp in [true, false]:
		for pair in [false, true]:
			var start := _post.bind(main, pair, stamp)
			if pair:
				start = main._choose_coop_seat.bind(start)
			var id := "PostPair" if pair else "PostSolo"
			var option := Menu.option(
				box, id if stamp else id + "Plain", "Co-op" if pair else "Solo", start
			)
			Menu.detail(option, "Postmark Punch" if stamp else "No stamp")
			choices.append(option)
	choices.append(Menu.option(box, "BackBtn", "Back", main._close_sub_panel))
	Menu.column(choices)


static func _post(main: Node, pair: bool, stamp := true) -> void:
	var run := preload("res://scripts/modes/last_post.gd").new()
	run.stamps_enabled = stamp
	run.pair = pair
	run.return_to_menu.connect(main._return_to_arcade)
	main._start_scene(run)


static func chase(main: Node, pair: bool, snapshot: Dictionary = {}) -> void:
	var run := preload("res://scripts/modes/truck_chase.gd").new()
	run.checkpoint = snapshot
	run.pair = pair
	run.return_to_menu.connect(main._return_to_arcade)
	main._start_scene(run)


static func cues(main: Node) -> void:
	var box: VBoxContainer = main._page("Sound check")
	main._back_action = trials.bind(main)
	Menu.label(box, "Special Delivery   /   Listen with or without the labels.", 17)
	var choices := []
	var sounds := [
		["Throw", "punch", 1.4, -13.0],
		["Return", "banana_parry", 1.0, -6.0],
		["Belt start", "unlock", 1.0, -6.0],
		["Near miss", "near_miss", 1.0, -6.0],
		["Delivery stamp", "stamp", 1.0, -6.0]
	]
	var buttons := []
	for i in sounds.size():
		var play := _listen.bind(sounds, i)
		var b := Menu.option(box, "Cue%d" % i, sounds[i][0], play)
		buttons.append(b)
		choices.append(b)
	var action := _shuffle.bind(box, buttons, sounds)
	var mix := Menu.option(box, "BlindBtn", "Shuffle and hide names", action)
	choices.append(mix)
	choices.append(Menu.option(box, "BackBtn", "Back", main._close_sub_panel))
	Menu.column(choices)


static func _listen(sounds: Array, index: int) -> void:
	var item: Array = sounds[index]
	AudioEngine.play_synth(item[1], item[2], item[2], item[3])


static func _shuffle(box: VBoxContainer, buttons: Array, sounds: Array) -> void:
	var mix := box.get_node("BlindBtn") as Button
	var hide_names := mix.text == "Shuffle and hide names"
	mix.text = "Reveal names" if hide_names else "Shuffle and hide names"
	if hide_names:
		sounds.shuffle()
	for i in sounds.size():
		var item: Array = sounds[i]
		buttons[i].text = "Sound %d" % [i + 1] if hide_names else item[0]
