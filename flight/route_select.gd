extends Control
## Pick Safe or Risky for the trip from the current dock to the other one.

const ROUTES: Array[StringName] = [&"safe", &"risky"]

var _dest: StringName


func _ready() -> void:
	if not GameState.in_progress:
		GameState.new_game()
	_dest = RouteData.dest_for(GameState.location, null)
	var bg := TextureRect.new()
	bg.texture = Art.texture(&"space_far")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var sa := Platform.safe_area()
	var root := VBoxContainer.new()
	root.position = sa.position + Vector2(8, 4)
	root.size = sa.size - Vector2(16, 8)
	root.add_theme_constant_override("separation", 6)
	add_child(root)
	var head := Label.new()
	head.text = "%s  >  %s" % [RouteData.DOCK_NAMES[RouteData.safe_dock(GameState.location)], RouteData.DOCK_NAMES[_dest]]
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


const HAZARD_HINTS := {"Dark matter": " - slows you, drains shield", "Weavers": " - shoot back"}


func _card(r: RouteData) -> Control:
	var bonus := GameState.balance.rp_arrival_bonus
	var stats := GameState.ship_stats()
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(_label(r.title))
	for h in r.hazards:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(_hazard_icon(h))
		row.add_child(_label(h + HAZARD_HINTS.get(h, "")))
		box.add_child(row)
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


## Hazard icon in a 32x16 slot: sprite frame 0, or a dithered dark-matter swatch.
func _hazard_icon(hazard: String) -> Control:
	var ids := {"Asteroids": &"asteroid_s", "Asteroid belt": &"asteroid_s", "Weavers": &"weaver"}
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(32, 16)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	if ids.has(hazard):
		var e := Art.entry(ids[hazard])
		var at := AtlasTexture.new()
		at.atlas = Art.texture(ids[hazard])
		at.region = Rect2(0, 0, e["size"][0], e["size"][1])
		t.texture = at
	else:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var d := 1.0 - Vector2(x - 7.5, y - 7.5).length() / 8.0
				if d * 1.6 > (Flight.BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0:
					img.set_pixel(x, y, Flight.DARK_A if d > 0.45 and (x + y) % 3 else Flight.DARK_B)
		t.texture = ImageTexture.create_from_image(img)
	return t
