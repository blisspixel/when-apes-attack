extends RefCounted

const Menu := preload("res://scripts/ui/menu_style.gd")
const Relay := preload("res://scripts/modes/special_delivery.gd")
const LOOKOUT := "res://lookout.html"


static func lookout(main: Node) -> void:
	var box: VBoxContainer = main._page("Lookout 3D", 630)
	main._back_action = main._open_arcade.bind("LookoutBtn")
	Menu.label(box, "Spot Fig's tags behind the King's cargo. One player, 45 seconds.", 17)
	Menu.label(box, "Opens an offline page in your browser. Close the tab to return.", 17)
	Menu.label(box, "Use A / D or choose webcam on that page. No video leaves it.", 17)
	var note := Menu.label(box, "", 15, Menu.GOLD)
	var play := Menu.option(box, "LaunchBtn", "Open in browser", launch.bind(note))
	Menu.column([play, Menu.option(box, "BackBtn", "Back", main._close_sub_panel)])


static func local_page() -> String:
	var page := FileAccess.get_file_as_bytes(LOOKOUT)
	if page.is_empty():
		return ""
	var path := ProjectSettings.globalize_path("user://lookout-3d.html")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return ""
	file.store_buffer(page)
	file.close()
	return path if FileAccess.get_file_as_bytes(path) == page else ""


static func launch(note: Label) -> void:
	var path := local_page()
	if path.is_empty() or OS.shell_open(path) != OK:
		note.text = "Could not open Lookout. Check the default browser."
	else:
		note.text = "Lookout opened. Close the browser tab when you finish."


static func trials(main: Node) -> void:
	var box: VBoxContainer = main._page("Field trials", 540)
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
	choices.append(Menu.option(box, "CueBtn", "Sound check", cues.bind(main)))
	choices.append(Menu.option(box, "BackBtn", "Back", main._close_sub_panel))
	Menu.column(choices)


static func chase(main: Node, pair: bool) -> void:
	var run := preload("res://scripts/modes/truck_chase.gd").new()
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
