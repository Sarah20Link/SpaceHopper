extends Control
## M1 prototype menu: pick a mode and a control scheme.

const FLIGHT := "res://flight/flight_proto.tscn"
const PLANET := "res://planet/planet_proto.tscn"


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	center.add_child(box)
	_add(box, "Flight A: relative drag", func(): _go(FLIGHT, "flight", InputRouter.FlightScheme.RELATIVE_DRAG))
	_add(box, "Flight B: stick + buttons", func(): _go(FLIGHT, "flight", InputRouter.FlightScheme.STICK))
	_add(box, "Planet A: stick + buttons", func(): _go(PLANET, "planet", InputRouter.PlanetScheme.STICK_BUTTONS))
	_add(box, "Planet B: zones + swipe", func(): _go(PLANET, "planet", InputRouter.PlanetScheme.ZONES_SWIPE))


func _add(box: Container, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(180, 36)
	b.pressed.connect(cb)
	box.add_child(b)


func _go(scene: String, mode: String, scheme: int) -> void:
	if mode == "flight":
		InputRouter.flight_scheme = scheme
	else:
		InputRouter.planet_scheme = scheme
	get_tree().change_scene_to_file(scene)
