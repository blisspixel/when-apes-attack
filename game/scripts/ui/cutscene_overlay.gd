extends CanvasLayer

## MS-Paint-Punk Comic-Panel Intermission Cutscenes (Issue #3)!
## Skippable story beats connecting the July 2000 camp art into Planet Simia-9 canon:
##   - "intro_crash":      Frodo crash-landing on the Alien Monkey Planet
##   - "pre_banana_plant": Arriving at the "DOG POOP MAKES ME CRY" sign outside the Banana Plant
##   - "victory_escape":   Blasting off Planet Simia-9 after overthrowing King Bananalator

signal cutscene_finished

const SCRIPTS: Dictionary = {
	"intro_crash": [
		{
			"title": "PLANET SIMIA-9 · ORBITAL ENTRY",
			"bg": "res://assets/bg/boss_arena.png",
			"speaker": "SHIP COMPUTER",
			"text": "WARNING: Hull breach! Escape pod jettisoned onto uncharted Primate World SIMIA-9. Wheelchair jetpack thrusters: 100%.",
			"accent": Color(0.0, 0.95, 1.0),
		},
		{
			"title": "CRASH SITE: MONKEY JUNGLE",
			"bg": "res://assets/bg/jungle.png",
			"speaker": "FRODO",
			"text": "Great. Alien monkeys everywhere, my pod is toast, and all I've got is Nick's 101-round pistol and a wheelchair with rockets. Let's roll.",
			"accent": Color(0.25, 1.0, 0.35),
		},
	],
	"pre_banana_plant": [
		{
			"title": "THE BANANA PLANT PERIMETER",
			"bg": "res://assets/bg/outside_bp.png",
			"speaker": "FRODO",
			"text": "'DOG POOP MAKES ME CRY'... What kind of alien industrial security budget is this?! Wait — that's the Bananalator 336 reactor ahead.",
			"accent": Color(1.0, 0.88, 0.15),
		},
		{
			"title": "MISSION: SABOTAGE BANANALATOR 336",
			"bg": "res://assets/bg/inside_bp.png",
			"speaker": "FRODO",
			"text": "Blow the 3 glowing reactor cores, survive the overdrive lockdown, and smash straight through that BOSS door!",
			"accent": Color(1.0, 0.4, 0.2),
		},
	],
	"victory_escape": [
		{
			"title": "KING BANANALATOR OVERTHROWN!",
			"bg": "res://assets/bg/boss_arena.png",
			"speaker": "FRODO",
			"text": "King Bananalator is green plasma dust! Grabbing the keys to that yellow pyramid starship and heading back to Earth — in style.",
			"accent": Color(0.25, 1.0, 0.35),
		},
		{
			"title": "26 YEARS IN THE MAKING (2000 → 2026+)",
			"bg": "res://assets/bg/credits.png",
			"speaker": "DIGIPEN CAMP CREW",
			"text": "Thanks for playing WHEN APES ATTACK! Built from the July 2000 DigiPen camp archive by Andrew, Brennen, Nick, Raj, Russ & Alistar.",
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

	var hint := Label.new()
	hint.text = "[SPACE / A / CLICK] NEXT PANEL    ·    [ESC / B] SKIP"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.65, 0.72, 0.9))
	vb.add_child(hint)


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
	_speaker_lbl.text = "%s (%d/%d):" % [str(p["speaker"]), _idx + 1, _panels.size()]
	_text_lbl.text = str(p["text"])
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
