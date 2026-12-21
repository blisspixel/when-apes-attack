extends CanvasLayer

## MS-Paint-Punk Comic-Panel Intermission Cutscenes (Issue #3)!
## Skippable story beats connecting the July 2000 camp art into Planet Simia-9 canon:
##   - "intro_crash":      Frodo crash-landing on the Alien Monkey Planet
##   - "pre_banana_plant": Arriving at the "DOG POOP MAKES ME CRY" sign outside the Banana Plant
##   - "victory_escape":   Blasting off Planet Simia-9 after overthrowing King Bananalator

signal cutscene_finished

const Art := preload("res://scripts/modes/kart_art.gd")

const SCRIPTS: Dictionary = {
	"intro_crash": [
		{
			"title": "SIMIA-9    /    ROYAL POST",
			"bg": "res://assets/bg/boss_arena.png",
			"speaker": "KING BANANALATOR",
			"text": "Every parcel delivered before it even leaves the factory. I sign for them myself.",
			"stamp": "100% DELIVERED",
			"accent": Color(1.0, 0.84, 0.17),
		},
		{
			"title": "MONKEY JUNGLE    /    UNSCHEDULED STOP",
			"bg": "res://assets/bg/jungle.png",
			"speaker": "SALVAGE MACHINE",
			"text": "One escape pod. Destination, Royal Salvage.",
			"stamp": "ITEM 01",
			"accent": Color(0.0, 0.95, 1.0),
		},
		{
			"title": "MONKEY JUNGLE    /    SHIPPING CORRECTION",
			"bg": "res://assets/arcade/crash.png",
			"speaker": "FRODO",
			"text": "Hey, I'm still in it!",
			"coop_text": "Hey, we're still in it!",
			"stamp": "2 ITEMS",
			"coop_stamp": "3 ITEMS",
			"accent": Color(1.0, 0.53, 0.2),
		},
	],
	"pre_banana_plant": [
		{
			"title": "THE BANANA PLANT    /    INCOMING MAIL",
			"bg": "res://assets/bg/outside_bp.png",
			"speaker": "FIG    /    LAST TREE, MOON",
			"text": "Dear Royal Post, the bench still hasn't arrived. Please "
				+ "stop sending me photos of the King sitting on it.",
			"stamp": "7TH REQUEST",
			"accent": Color(1.0, 0.88, 0.15),
		},
		{
			"title": "BANANALATOR 336    /    RETURNS",
			"bg": "res://assets/bg/inside_bp.png",
			"speaker": "FRODO",
			"text": "Three cores keep that stamp running. I'll take them out. "
				+ "Then I'm taking the bench through that BOSS door.",
			"coop_speaker": "TURBO",
			"coop_text": "Three cores run that stamp. I'll take the far one. "
				+ "You get the other two. We both carry the bench.",
			"accent": Color(1.0, 0.4, 0.2),
		},
	],
	"victory_escape": [
		{
			"title": "LAST TREE    /    ONE REAL DELIVERY",
			"bg": "res://assets/bg/boss_arena.png",
			"speaker": "FIG",
			"text": "That nick in the top slat. Just like the one at my stop. Scoot over, Pip.",
			"delivered": true,
			"stamp": "SIGNED BY FIG",
			"accent": Color(0.45, 1.0, 0.35),
		},
		{
			"title": "FIRST BREAK SINCE JULY 2000",
			"bg": "res://assets/bg/pause.png",
			"speaker": "PIP",
			"text": "Somebody take the sign. Lou's been standing up in his sleep since July.",
			"accent": Color(0.25, 1.0, 0.88),
		},
		{
			"title": "THE FLIGHT HOME    /    JULY 2000 TO TODAY",
			"bg": "res://assets/bg/credits.png",
			"speaker": "DIGIPEN SUMMER COMPUTER CAMP",
			"text": "One week in July. Six friends and a jungle. Thanks to "
				+ "Andrew, Brennen, Nick, Raj, Russ and Alistar for getting us here.",
			"accent": Color(1.0, 0.9, 0.2),
		},
	],
}

var _panels: Array = []
var _idx: int = 0
var _active: bool = false

var _root: ColorRect
var _title_lbl: Label
var _img_rect: TextureRect
var _speaker_lbl: Label
var _text_lbl: Label
var _frame_style: StyleBoxFlat
var _stamp: Label
var _hint_lbl: Label
var _delivery := Node2D.new()


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _build_ui() -> void:
	_root = ColorRect.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.color = Color(0.02, 0.025, 0.06, 0.96)
	_root.visible = false
	add_child(_root)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	center.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	_title_lbl.add_theme_constant_override("outline_size", 4)
	vb.add_child(_title_lbl)

	# Comic panel frame
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(660, 290)
	frame.clip_contents = true
	_frame_style = StyleBoxFlat.new()
	_frame_style.bg_color = Color.BLACK
	_frame_style.border_width_left = 4
	_frame_style.border_width_right = 4
	_frame_style.border_width_top = 4
	_frame_style.border_width_bottom = 4
	_frame_style.border_color = Color(0.0, 0.95, 1.0)
	_frame_style.corner_radius_top_left = 6
	_frame_style.corner_radius_top_right = 6
	_frame_style.corner_radius_bottom_left = 6
	_frame_style.corner_radius_bottom_right = 6
	frame.add_theme_stylebox_override("panel", _frame_style)
	vb.add_child(frame)

	_img_rect = TextureRect.new()
	_img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_img_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_img_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(_img_rect)
	_img_rect.add_child(_delivery)
	_delivery.draw.connect(_rest_stop)

	_stamp = Label.new()
	_stamp.position = Vector2(347, 219)
	_stamp.rotation = -0.10
	_stamp.size = Vector2(282, 46)
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp.add_theme_font_size_override("font_size", 24)
	_stamp.add_theme_color_override("font_color", Color("#ffdf66"))
	var ink := StyleBoxFlat.new()
	ink.bg_color = Color("#271945")
	ink.border_color = Color("#ffdf66")
	ink.set_border_width_all(3)
	_stamp.add_theme_stylebox_override("normal", ink)
	_img_rect.add_child(_stamp)

	# Dialogue speech box
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(660, 102)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.08, 0.1, 0.18)
	bsb.border_width_left = 2
	bsb.border_width_right = 2
	bsb.border_width_top = 2
	bsb.border_width_bottom = 2
	bsb.border_color = Color(1.0, 0.9, 0.2)
	bsb.corner_radius_top_left = 6
	bsb.corner_radius_top_right = 6
	bsb.corner_radius_bottom_left = 6
	bsb.corner_radius_bottom_right = 6
	bsb.content_margin_left = 16
	bsb.content_margin_right = 16
	bsb.content_margin_top = 10
	bsb.content_margin_bottom = 10
	box.add_theme_stylebox_override("panel", bsb)
	vb.add_child(box)

	var dvb := VBoxContainer.new()
	box.add_child(dvb)

	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_size_override("font_size", 14)
	_speaker_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
	dvb.add_child(_speaker_lbl)

	_text_lbl = Label.new()
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_text_lbl.add_theme_font_size_override("font_size", 16)
	_text_lbl.add_theme_color_override("font_color", Color.WHITE)
	dvb.add_child(_text_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.text = "[SPACE / ENTER / CLICK] NEXT PANEL    ·    [ESC] SKIP"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", Color(0.65, 0.72, 0.9))
	vb.add_child(_hint_lbl)


func _rest_stop() -> void:
	var center := Vector2(486, 221)
	_delivery.draw_set_transform(center, 0, Vector2.ONE * 1.24)
	Art.bench(_delivery)
	for i in 3:
		var id: int = [3, 4, 2][i]
		var seat := center + Vector2((i - 1) * 75, -36)
		_delivery.draw_set_transform(seat, 0)
		Art.disc(_delivery, Vector2(0, -26), 25, Art.COLORS[id])
		for side in [-1, 1]:
			var foot := Vector2(side * 14, 8)
			_delivery.draw_line(Vector2(side * 9, -18), foot, Art.INK, 14)
			Art.disc(_delivery, foot, 9, Art.FUR[id])
		var lean := 0.24 if id == 4 else -0.08
		_delivery.draw_set_transform(seat + Vector2(0, -58), lean, Vector2.ONE * 0.66)
		Art.pilot(_delivery, id, true)
	_delivery.draw_set_transform(Vector2.ZERO, 0)


func is_active() -> bool:
	return _active


func play_cutscene(cutscene_id: String) -> void:
	if not SCRIPTS.has(cutscene_id):
		cutscene_finished.emit()
		return
	_panels = SCRIPTS[cutscene_id]
	_idx = 0
	_active = true
	_root.visible = true
	get_tree().paused = true
	_show_panel()


func _show_panel() -> void:
	var p: Dictionary = _panels[_idx]
	var acc: Color = p["accent"]
	_title_lbl.text = str(p["title"])
	_title_lbl.add_theme_color_override("font_color", acc)
	_frame_style.border_color = acc
	_img_rect.texture = load(str(p["bg"]))
	_delivery.visible = p.get("delivered", false)
	_stamp.position.x = 32 if _delivery.visible else 347
	var speaker: String = p.get("coop_speaker", p.speaker) if GameData.coop_mode else p.speaker
	_speaker_lbl.text = "%s    /    %d of %d" % [speaker, _idx + 1, _panels.size()]
	_text_lbl.text = p.get("coop_text", p.text) if GameData.coop_mode else p.text
	_stamp.text = p.get("coop_stamp", p.get("stamp", "")) if GameData.coop_mode else p.get("stamp", "")
	_stamp.visible = not _stamp.text.is_empty()
	_img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED \
		if p.bg.ends_with("credits.png") or p.bg.ends_with("pause.png") \
		else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_hint_lbl.text = "[A] NEXT PANEL    ·    [B] SKIP" if GameData.using_gamepad else "[SPACE / ENTER / CLICK] NEXT PANEL    ·    [ESC] SKIP"
	AudioEngine.play_synth("banana", 1.1, 1.25, -10.0)


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	var skip := false
	var advance := false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			skip = true
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			advance = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	elif event is InputEventJoypadButton and event.pressed:
		if SeatInput.gameplay_active and not SeatInput.is_device_active_for_current_mode(event.device):
			return
		if event.button_index == JOY_BUTTON_B:
			skip = true
		elif event.button_index == JOY_BUTTON_A:
			advance = true

	if skip:
		get_viewport().set_input_as_handled()
		_finish()
	elif advance:
		get_viewport().set_input_as_handled()
		_idx += 1
		if _idx >= _panels.size():
			_finish()
		else:
			_show_panel()


func _finish() -> void:
	_active = false
	_root.visible = false
	get_tree().paused = false
	cutscene_finished.emit()
