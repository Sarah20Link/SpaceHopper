extends Control
## Galaxy map: tap a charted destination, then pick Safe or Risky and Launch.

const HINTS := {"Dark matter": " - slows you, drains shield", "Weavers": " - shoot back", "Black hole": " - pulls you in"}
const MARKER := Vector2(44, 44)  ## tap target
const COL_OK := Color("29bddb")
const COL_SEL := Color("f2c14e")
const COL_LOCK := Color("5a6275")

var _from: StringName
var _dest := &""
var _map: Control
var _hint: Label
var _cards: HBoxContainer


func _ready() -> void:
	if not GameState.in_progress:
		GameState.new_game()
	_from = RouteData.safe_dock(GameState.location)
	add_child(AnimBg.new())
	var box := UiUtil.safe_box(self)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	box.add_child(col)
	_map = Control.new()
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.draw.connect(_draw_map)
	_map.resized.connect(_map.queue_redraw)
	col.add_child(_map)
	_map.gui_input.connect(_map_input)
	for id: StringName in RouteData.DESTS:  # TextureRect nodes: draw_texture rendered these icons solid white
		var t := TextureRect.new()
		t.texture = Art.texture(RouteData.DESTS[id]["icon"])
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.modulate = Color.WHITE if GameState.is_charted(id) else Color(0.25, 0.25, 0.3)
		t.anchor_left = RouteData.DESTS[id]["pos"].x
		t.anchor_right = t.anchor_left
		t.anchor_top = RouteData.DESTS[id]["pos"].y
		t.anchor_bottom = t.anchor_top
		var h := t.texture.get_size() / 2.0
		t.offset_left = -h.x
		t.offset_right = h.x
		t.offset_top = -h.y
		t.offset_bottom = h.y
		_map.add_child(t)
	var back := UiUtil.button("Back", func() -> void: Scenes.go(get_tree(), Scenes.DOCK))
	back.custom_minimum_size = Vector2(64, 32)
	back.position = Vector2.ZERO
	_map.add_child(back)
	var bottom := Control.new()
	bottom.custom_minimum_size = Vector2(0, 136)
	col.add_child(bottom)
	_hint = UiUtil.label("Choose a destination")
	_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_child(_hint)
	_cards = HBoxContainer.new()
	_cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cards.add_theme_constant_override("separation", 8)
	_cards.hide()
	bottom.add_child(_cards)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Scenes.go(get_tree(), Scenes.DOCK)


func _pick(id: StringName) -> void:
	if id == _from:
		_say("You are here")
	elif not GameState.is_charted(id):
		_say("Not charted yet")
	else:
		_dest = id
		_hint.hide()
		for c in _cards.get_children():
			c.queue_free()
		var ids := RouteData.routes_for(_from, id)
		if ids.is_empty():
			_say("No route from here - go via the chain")
			return
		_cards.show()
		for rid in ids:
			_cards.add_child(_card(RouteData.load_route(rid)))
	_map.queue_redraw()


## Tap picks the nearest marker within MARKER reach (touch is emulated as mouse).
func _map_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	for id: StringName in RouteData.DESTS:
		var c: Vector2 = RouteData.DESTS[id]["pos"] * _map.size
		if absf(event.position.x - c.x) <= MARKER.x / 2.0 and absf(event.position.y - c.y) <= MARKER.y / 2.0:
			_pick(id)
			return


func _say(t: String) -> void:
	_dest = &""
	_cards.hide()
	_hint.text = t
	_hint.show()


func _draw_map() -> void:
	var font := ThemeDB.fallback_font
	var a: Vector2 = RouteData.DESTS[_from]["pos"] * _map.size
	for id: StringName in RouteData.neighbors(_from):  # dotted lines only along legs from here
		var c: Vector2 = RouteData.DESTS[id]["pos"] * _map.size
		var n := int(a.distance_to(c) / 6.0)
		for i in range(1, n):
			_map.draw_circle(a.lerp(c, float(i) / n), 1.0, Color(COL_OK, 0.6))
	for id: StringName in RouteData.DESTS:
		var d: Dictionary = RouteData.DESTS[id]
		var c: Vector2 = d["pos"] * _map.size
		var charted := GameState.is_charted(id)
		var col := COL_LOCK if not charted else (COL_SEL if id == _dest else COL_OK)
		var tex := Art.texture(d["icon"])
		if id == _dest or id == _from:
			_map.draw_arc(c, tex.get_size().x / 2.0 + 3.0, 0, TAU, 24, col, 1.5)
		var text: String = d["name"] if charted else "???"
		_map.draw_string(font, c + Vector2(-50, tex.get_size().y / 2.0 + 12), text, HORIZONTAL_ALIGNMENT_CENTER, 100, 10, col)
		if id == _from:
			_map.draw_string(font, c + Vector2(-50, -tex.get_size().y / 2.0 - 6), "You are here", HORIZONTAL_ALIGNMENT_CENTER, 100, 10, COL_SEL)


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
		row.add_child(_label(h + HINTS.get(h, "")))
		box.add_child(row)
	box.add_child(_label("%d s  |  RP %d-%d  |  Shield %d / %d" % [r.duration, r.rp_min + bonus, r.rp_max + bonus, ceili(GameState.shield), ceili(stats.shield_max)]))
	var go := Button.new()
	go.text = "Launch"
	go.custom_minimum_size = Vector2(0, 28)
	go.pressed.connect(func() -> void: Scenes.go(get_tree(), Scenes.FLIGHT, {"route": r.id, "to": RouteData.dest_for(_from, _dest)}))
	box.add_child(go)
	return panel


func _label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 10)
	return l


## Hazard icon in a 32x16 slot: sprite frame 0, or a dithered dark-matter swatch.
func _hazard_icon(hazard: String) -> Control:
	var ids := {"Asteroids": &"asteroid_s", "Asteroid belt": &"asteroid_s", "Debris field": &"asteroid_m", "Weavers": &"weaver"}
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(32, 16)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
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
				if hazard == "Black hole":
					if d > 0.0:
						img.set_pixel(x, y, Color.BLACK if d > 0.6 else Flight.DARK_A)
				elif d * 1.6 > (Flight.BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0:
					img.set_pixel(x, y, Flight.DARK_A if d > 0.45 and (x + y) % 3 else Flight.DARK_B)
		t.texture = ImageTexture.create_from_image(img)
	return t
