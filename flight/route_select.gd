extends Control
## Galaxy map: tap a charted destination, then pick Safe or Risky and Launch.

const ROUTES: Array[StringName] = [&"safe", &"risky"]
const HINTS := {"Dark matter": " - slows you, drains shield", "Weavers": " - shoot back"}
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
	for id: StringName in RouteData.DESTS:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE if id == _from else Control.FOCUS_ALL
		b.custom_minimum_size = MARKER
		var p: Vector2 = RouteData.DESTS[id]["pos"]
		b.anchor_left = p.x
		b.anchor_right = p.x
		b.anchor_top = p.y
		b.anchor_bottom = p.y
		b.offset_left = -MARKER.x / 2.0
		b.offset_right = MARKER.x / 2.0
		b.offset_top = -MARKER.y / 2.0
		b.offset_bottom = MARKER.y / 2.0
		b.pressed.connect(_pick.bind(id))
		_map.add_child(b)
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
		_cards.show()
		for rid in ROUTES:
			_cards.add_child(_card(RouteData.load_route(rid)))
	_map.queue_redraw()


func _say(t: String) -> void:
	_dest = &""
	_cards.hide()
	_hint.text = t
	_hint.show()


func _draw_map() -> void:
	var font := ThemeDB.fallback_font
	var a: Vector2 = RouteData.DESTS[_from]["pos"] * _map.size
	for id: StringName in RouteData.DESTS:
		var d: Dictionary = RouteData.DESTS[id]
		var c: Vector2 = d["pos"] * _map.size
		if GameState.is_charted(id) and id != _from:
			var n := int(a.distance_to(c) / 6.0)
			for i in range(1, n):
				_map.draw_circle(a.lerp(c, float(i) / n), 1.0, Color(COL_OK, 0.6))
		var col := COL_LOCK if not GameState.is_charted(id) else (COL_SEL if id == _dest else COL_OK)
		_map.draw_circle(c, 9.0 if id == _dest else 7.0, col.darkened(0.5))
		_map.draw_arc(c, 9.0 if id == _dest else 7.0, 0, TAU, 24, col, 2.0)
		var text: String = d["name"] if GameState.is_charted(id) else "???"
		_map.draw_string(font, c + Vector2(-50, 24), text, HORIZONTAL_ALIGNMENT_CENTER, 100, 10, col)
		if id == _from:
			_map.draw_circle(c, 3.0, COL_SEL)
			_map.draw_string(font, c + Vector2(-50, -14), "You are here", HORIZONTAL_ALIGNMENT_CENTER, 100, 10, COL_SEL)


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
	var ids := {"Asteroids": &"asteroid_s", "Asteroid belt": &"asteroid_s", "Weavers": &"weaver"}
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
				if d * 1.6 > (Flight.BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0:
					img.set_pixel(x, y, Flight.DARK_A if d > 0.45 and (x + y) % 3 else Flight.DARK_B)
		t.texture = ImageTexture.create_from_image(img)
	return t
