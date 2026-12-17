extends Control

## Still dioramas use the playable road, without a second simulation,
## control ownership or audio in the menu.
const Menu := preload("res://scripts/ui/menu_style.gd")
const Rally := preload("res://scripts/modes/kart_race.gd")

var route := -1
var course: Rally.Course
var drivers := [0]
var racers := []
var _view := Rally.View.new()


func _ready() -> void:
	name = "RoadPreview"
	clip_contents = true
	position = Vector2(24, 20)
	size = Vector2(452, 452)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.field = self
	_view.scale = Vector2.ONE * (452.0 / 540)
	_view.position.x = (size.x - 960 * _view.scale.x) / 2
	add_child(_view)
	_view.set_process(false)
	preview(0)


func preview(index: int) -> void:
	if route == index:
		return
	route = index
	course = Rally.Course.new(route)
	racers.clear()
	var metre: int = [26, 1258, 1408][route]
	for i in 4:
		var kart := Rally.Driver.new([0, 5, 2, 3][i], i, 1)
		kart.distance = metre + [0, 12, 23, 36][i]
		kart.rider_x = [-0.25, 0.28, -0.48, 0.04][i]
		kart.speed = 54
		kart.boost = 1 if i == 0 else 0
		racers.append(kart)
	_view.queue_redraw()


func show_route(index: int, caption: Label) -> void:
	preview(index)
	caption.text = Rally.Course.TIPS[index]


func routes(
	box: VBoxContainer, caption: Label, choose: Callable, back: Callable, selected: int
) -> void:
	box.add_theme_constant_override("separation", 25)
	var heading := Menu.label(box, "CANOPY RALLY", 29, Menu.GOLD)
	heading.add_theme_font_override("font", Menu.lettering())
	var choices := []
	for i in Rally.Course.TITLES.size():
		var b := Menu.option(box, "Road%d" % i, Rally.Course.TITLES[i], choose.bind(i), 20)
		Menu.detail(b, ["Easy", "Medium", "Hard"][i])
		b.focus_entered.connect(show_route.bind(i, caption))
		choices.append(b)
	var leave := Menu.option(box, "RoadBackBtn", "Back", back)
	leave.alignment = HORIZONTAL_ALIGNMENT_CENTER
	choices.append(leave)
	Menu.column(choices, choices[selected])
