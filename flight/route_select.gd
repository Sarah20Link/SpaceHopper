extends Control
## Pick Safe or Risky for the trip from the current dock to the other one.

const ROUTES: Array[StringName] = [&"safe", &"risky"]
const DARK_COLOR := Color("5e1c7a")

var _dest: StringName


func _ready() -> void:
	if not GameState.in_progress:
		GameState.new_game()
	_dest = RouteData.other_dock(GameState.location)
	var sa := Platform.safe_area()
	var root := VBoxContainer.new()
	root.position = sa.position + Vector2(8, 4)
	root.size = sa.size - Vector2(16, 8)
	root.add_theme_constant_override("separation", 6)
	add_child(root)
	var head := Label.new()
	head.text = "%s  >  %s" % [RouteData.DOCK_NAMES[GameState.location], RouteData.DOCK_NAMES[_dest]]
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(head)
	var cards := HBoxContainer.new()
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 8)
	root.add_child(cards)
	for rid in ROUTES:
		cards.add_child(_card(RouteData.load_route(rid)))
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(80, 28)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void: Scenes.go(get_tree(), Scenes.DOCK))
	root.add_child(back)


func _card(r: RouteData) -> Control:
	var bonus := GameState.balance.rp_arrival_bonus
	var stats := GameState.ship_stats()
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(_label(r.title))
	var icons := HBoxContainer.new()
	box.add_child(icons)
	for h in r.hazards:
		icons.add_child(_hazard_icon(h))
	box.add_child(_label(", ".join(r.hazards)))
	box.add_child(_label("%d s  |  RP %d-%d" % [r.duration, r.rp_min + bonus, r.rp_max + bonus]))
	box.add_child(_label("Shield %d / %d" % [ceili(GameState.shield), ceili(stats.shield_max)]))
	var go := Button.new()
	go.text = "Launch"
	go.custom_minimum_size = Vector2(0, 28)
	go.pressed.connect(func() -> void: Scenes.go(get_tree(), Scenes.FLIGHT, {"route": r.id, "to": _dest}))
	box.add_child(go)
	return panel


func _label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 10)
	return l


## Hazard icon: first frame of the matching sprite; dark matter is a palette swatch.
func _hazard_icon(hazard: String) -> Control:
	var ids := {"Asteroids": &"asteroid_m", "Asteroid belt": &"asteroid_m", "Weavers": &"weaver"}
	if not ids.has(hazard):
		var c := ColorRect.new()
		c.color = DARK_COLOR
		c.custom_minimum_size = Vector2(16, 16)
		return c
	var e := Art.entry(ids[hazard])
	var at := AtlasTexture.new()
	at.atlas = Art.texture(ids[hazard])
	at.region = Rect2(0, 0, e["size"][0], e["size"][1])
	var t := TextureRect.new()
	t.texture = at
	t.stretch_mode = TextureRect.STRETCH_KEEP
	return t
