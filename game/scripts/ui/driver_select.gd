extends RefCounted

const Menu := preload("res://scripts/ui/menu_style.gd")
const Rally := preload("res://scripts/modes/kart_race.gd")


static func populate(box: VBoxContainer, first: int, pick: Callable, close: Callable) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for id in Rally.Art.NAMES.size():
		var b := Menu.option(grid, "Driver%d" % id, "", pick.bind(id))
		b.custom_minimum_size = Vector2(210, 153)
		b.disabled = id == first
		if b.disabled:
			b.focus_mode = Control.FOCUS_NONE
		b.draw.connect(_driver_card.bind(b, id))
	var back := Menu.option(box, "DriverBackBtn", "Back", close)
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	grid.get_child(1 if first == 0 else 0).grab_focus()


static func _driver_card(b: Button, id: int) -> void:
	var color := Menu.INK if b.has_focus() else Menu.PAPER
	var centre := Vector2(b.size.x / 2, 107)
	Rally.Art.kart(b, Transform2D(0, Vector2.ONE * 0.60, 0, centre), id, true)
	var font := b.get_theme_font("font")
	b.draw_string(
		font, Vector2(0, 127), Rally.Art.NAMES[id], HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 18, color
	)
	var copy: String = "Player 1" if b.disabled else Rally.Driver.TRAITS[id]
	b.draw_string(
		ThemeDB.fallback_font,
		Vector2(0, 146),
		copy,
		HORIZONTAL_ALIGNMENT_CENTER,
		b.size.x,
		14,
		color
	)
