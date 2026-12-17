extends RefCounted

## The cover's cut-out lettering carries through to the selected option.
const INK := Color("#101329")
const PAPER := Color("#fff7dc")
const GOLD := Color("#ffda39")
const NOTE := Color("#b5c0d5")


static func lettering(tilt := true) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 1.25
	if tilt:
		font.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.10, 1), Vector2.ZERO)
	return font


static func label(parent: Control, copy: String, px: int, color := PAPER) -> Label:
	var line := Label.new()
	line.text = copy
	line.add_theme_font_size_override("font_size", px)
	line.add_theme_color_override("font_color", color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	return line


static func button(copy: String, px := 17, centered := false) -> Button:
	var b := Button.new()
	b.text = copy
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", lettering(px >= 20))
	b.add_theme_font_size_override("font_size", px)
	var base := StyleBoxFlat.new()
	base.bg_color = Color.TRANSPARENT
	base.set_content_margin_all(4)
	base.content_margin_left = 14
	base.content_margin_right = 14
	var selected := base.duplicate() as StyleBoxFlat
	selected.bg_color = GOLD
	selected.skew = Vector2(-0.13, -0.009)
	for state in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, base)
	b.add_theme_color_override("font_disabled_color", NOTE)
	b.add_theme_color_override("font_hover_color", PAPER)
	b.focus_entered.connect(b.add_theme_color_override.bind("font_hover_color", INK))
	b.focus_exited.connect(b.add_theme_color_override.bind("font_hover_color", PAPER))
	b.add_theme_color_override("font_color", PAPER)
	for state in ["focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, selected)
		b.add_theme_color_override("font_" + state + "_color", INK)
	# A parked mouse must never select an item as a new screen appears.
	b.gui_input.connect(
		func(event: InputEvent) -> void:
			if event is InputEventMouseMotion and event.relative != Vector2.ZERO and not b.disabled:
				b.grab_focus()
	)
	return b


static func detail(b: Button, copy: String) -> Label:
	var note := label(b, copy, 14, NOTE)
	note.name = "Detail"
	note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	note.offset_right = -16
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.focus_entered.connect(note.add_theme_color_override.bind("font_color", INK))
	b.focus_exited.connect(note.add_theme_color_override.bind("font_color", NOTE))
	return note


static func option(parent: Control, id: String, copy: String, action: Callable, px := 17) -> Button:
	var b := button(copy, px, parent is HBoxContainer)
	b.name = id
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	b.pressed.connect(action)
	return b


static func column(buttons: Array, first: Button = null) -> void:
	for i in buttons.size():
		var b: Button = buttons[i]
		b.focus_neighbor_top = b.get_path_to(buttons[i - 1])
		b.focus_neighbor_bottom = b.get_path_to(buttons[(i + 1) % buttons.size()])
		b.focus_neighbor_left = b.get_path()
		b.focus_neighbor_right = b.get_path()
	(first if first else buttons[0]).grab_focus()
