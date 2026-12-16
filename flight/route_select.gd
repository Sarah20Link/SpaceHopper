class_name RouteSelect
extends Control
## Galaxy map: tap a charted destination, then pick Safe or Risky and Launch.

const HINTS := {"Dark matter": " - slows you, drains shield", "Weavers": " - shoot back", "Black hole": " - pulls you in"}
const MARKER := Vector2(44, 44)  ## tap target
const COL_OK := Color("29bddb")
const COL_SEL := Color("f2c14e")
const COL_LOCK := Color("8a93b0")

var _from: StringName
var _dest := &""
var _map: Control
var _hint: Label
var _side: Control
var _cards: VBoxContainer


func _ready() -> void:
	if not GameState.in_progress:
		GameState.new_game()
	_from = RouteData.safe_dock(GameState.location)
	var bg := ColorRect.new()
	bg.color = Color("070a1c")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var box := UiUtil.safe_box(self)
	Monetization.banner_for(box)
	var row := HBoxContainer.new()  # the route cards take a side column, so the map just narrows and never hides a marker
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	_map = Control.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.clip_contents = true
	_map.draw.connect(_draw_map)
	_map.resized.connect(_map.queue_redraw)
	row.add_child(_map)
	_map.gui_input.connect(_map_input)
	_add_galaxy()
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
	_hint = UiUtil.label("Choose a destination")
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -16
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(_hint)
	_side = Control.new()
	_side.custom_minimum_size = Vector2(200, 0)
	_side.hide()
	row.add_child(_side)
	_cards = VBoxContainer.new()
	_cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 6)
	_side.add_child(_cards)


## Dim pixel-art spiral galaxy plus two twinkling star layers, stretched over the map.
func _add_galaxy() -> void:
	var layers := [[galaxy_image(), 0.6], [sparkle_image(1), 1.0], [sparkle_image(2), 1.0]]
	for i in layers.size():
		var t := TextureRect.new()
		t.texture = ImageTexture.create_from_image(layers[i][0])
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.modulate.a = layers[i][1]
		_map.add_child(t)
		if i > 0:
			var tw := t.create_tween().set_loops()
			tw.tween_interval(i * 1.1)
			tw.tween_property(t, "modulate:a", 0.15, 1.6).set_trans(Tween.TRANS_SINE)
			tw.tween_property(t, "modulate:a", 1.0, 1.6).set_trans(Tween.TRANS_SINE)


const GAL := 160  ## galaxy texture size in px
const ARMS := 3
const PAL := [Color("1a1a52"), Color("3b2a80"), Color("2a6f9c"), Color("29bddb"), Color("9fe3f2")]


static func _arm_angle(k: int, r: float) -> float:
	return k * TAU / ARMS + 3.2 * r


## Deterministic: glowing gold/white core, dithered violet/teal arms, dust lanes, scattered stars.
static func galaxy_image() -> Image:
	var img := Image.create(GAL, GAL, false, Image.FORMAT_RGBA8)
	var c := GAL / 2.0
	for y in GAL:
		for x in GAL:
			var dx := (x + 0.5 - c) / c
			var dy := (y + 0.5 - c) / c
			var r := sqrt(dx * dx + dy * dy)
			if r >= 1.0:
				continue
			var th := atan2(dy, dx)
			var arm := 0.0
			var dust := 0.0
			for k in ARMS:
				var d := wrapf(th - _arm_angle(k, r), -PI, PI)
				arm = maxf(arm, exp(-d * d / (0.35 + 0.3 * (1.0 - r))))
				dust = maxf(dust, exp(-pow((d - 0.7) / 0.16, 2.0)) * smoothstep(0.1, 0.3, r))
			var core := exp(-pow(r / 0.1, 2.0))
			var v := (0.12 + arm * 0.9) * pow(1.0 - r, 0.9) * (1.0 - 0.85 * dust) + core
			var q := int(v * 5.0 + (Flight.BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0)
			if q <= 0:
				continue
			var col: Color = PAL[mini(q, PAL.size()) - 1]
			if core > 0.75:
				col = Color("fff3c8")
			elif core > 0.4:
				col = Color("f2c14e")
			elif core > 0.25:
				col = Color("c9923a")
			img.set_pixel(x, y, col)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1138
	for i in 520:  # stars along the arms
		var r := pow(rng.randf(), 0.8) * 0.95
		var th := _arm_angle(rng.randi() % ARMS, r) + rng.randfn(0.0, 0.3 * (1.3 - r))
		var p := Vector2i(roundi(c + cos(th) * r * c), roundi(c + sin(th) * r * c))
		if p.x >= 0 and p.y >= 0 and p.x < GAL and p.y < GAL:
			img.set_pixelv(p, [Color("cfe9ff"), Color("29bddb"), Color("f2e6b0"), Color("a58cff")][rng.randi() % 4])
	for i in 90:  # faint field stars everywhere
		img.set_pixel(rng.randi() % GAL, rng.randi() % GAL, Color(0.6, 0.65, 0.9, 0.5))
	return img


## A sparse set of bright stars; two seeds twinkle out of phase.
static func sparkle_image(seed_: int) -> Image:
	var img := Image.create(GAL, GAL, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 * seed_
	for i in 26:
		var p := Vector2i(1 + rng.randi() % (GAL - 2), 1 + rng.randi() % (GAL - 2))
		img.set_pixelv(p, Color.WHITE)
		if i % 4 == 0:
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				img.set_pixelv(p + o, Color(0.7, 0.85, 1.0, 0.45))
	return img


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
		for c in _cards.get_children():
			c.queue_free()
		var ids := RouteData.routes_for(_from, id)
		if ids.is_empty():
			_say("No route from here - go via the chain")
			return
		_hint.text = ""
		_side.show()
		for rid in ids:
			_cards.add_child(_card(RouteData.load_route(rid)))
	_map.queue_redraw()


## Tap picks the nearest marker within MARKER reach (touch is emulated as mouse).
func _map_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	for id: StringName in _all_pos():
		var c: Vector2 = _all_pos()[id] * _map.size
		if absf(event.position.x - c.x) <= MARKER.x / 2.0 and absf(event.position.y - c.y) <= MARKER.y / 2.0:
			_pick(id)
			return


func _all_pos() -> Dictionary:
	var out := RouteData.DECOR.duplicate()
	for id: StringName in RouteData.DESTS:
		out[id] = RouteData.DESTS[id]["pos"]
	return out


func _say(t: String) -> void:
	_dest = &""
	_side.hide()
	_hint.text = t


func _draw_map() -> void:
	var font := ThemeDB.fallback_font
	var a: Vector2 = RouteData.DESTS[_from]["pos"] * _map.size
	for id: StringName in RouteData.neighbors(_from):  # curved hyperlanes only along legs from here; dashed if not charted yet
		var c: Vector2 = RouteData.DESTS[id]["pos"] * _map.size
		var mid := a.lerp(c, 0.5) + (c - a).orthogonal() * 0.15
		var ok := GameState.is_charted(id)
		var n := int(a.distance_to(c) / 5.0)
		for i in range(1, n):
			if ok or (i / 3) % 2 == 0:
				_map.draw_circle(a.lerp(mid, float(i) / n).lerp(mid.lerp(c, float(i) / n), float(i) / n), 1.0, Color(COL_OK, 0.7 if ok else 0.3))
	for id: StringName in RouteData.DECOR:
		var c: Vector2 = RouteData.DECOR[id] * _map.size
		_map.draw_circle(c, 2.0, Color(COL_LOCK, 0.8))
		_text(font, c + Vector2(-50, 14), "???", Color(COL_LOCK, 0.8))
	for id: StringName in RouteData.DESTS:
		var d: Dictionary = RouteData.DESTS[id]
		var c: Vector2 = d["pos"] * _map.size
		var charted := GameState.is_charted(id)
		var col := COL_LOCK if not charted else (COL_SEL if id == _dest else COL_OK)
		var tex := Art.texture(d["icon"])
		if id == _dest or id == _from:
			_map.draw_arc(c, tex.get_size().x / 2.0 + 3.0, 0, TAU, 24, col, 1.5)
		var text: String = d["name"] if charted else "???"
		_text(font, c + Vector2(-50, tex.get_size().y / 2.0 + 12), text, col)
		if id == _from:
			_text(font, c + Vector2(-50, -tex.get_size().y / 2.0 - 6), "You are here", COL_SEL)


func _text(font: Font, pos: Vector2, text: String, col: Color) -> void:
	_map.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 100, 10, 4, Color(0.02, 0.03, 0.1, 0.95))
	_map.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 100, 10, col)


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
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
