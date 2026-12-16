extends Node2D
## Builds the level for the current planet (PlanetData of GameState.location) from its map (see MapParser).
## Fixed markers: S ship+pad, P pilot start, o ore, d data core, M ability module, B beacon,
## L arena lock wall, T arena trigger, W boss. Other glyphs come from PlanetData: enemies, hazards, gates.

const T := MapParser.TILE
## Gate look per glyph: sprite, hurts without the ability, tint. G = heat curtain, I = Ion door.
const GATE_LOOK := {"G": [&"heat_curtain", true, Color.WHITE], "I": [&"ion_door", false, Color.WHITE],
	"Y": [&"heat_curtain", true, Color(0.55, 1.0, 0.45)]}  # Y = dense spore wall
const BG_Y := 0.08  ## vertical camera factor for backdrops, clamped so mesas stay in view

@export var look_ahead := 40.0

var data: PlanetData
var _flag_boss: StringName
var _claimed_now := false
var _map: Dictionary
var _walls := TileMapLayer.new()
var _pilot: Pilot
var _camera: Camera2D
var _hud: PlanetHud
var _boss: Boss
var _ship_pos := Vector2.ZERO
var _lock_cells: Array[Vector2i] = []
var _locked := false
var _leaving := false
var _bg: Array = []  ## [Sprite2D, parallax, bottom_y_at_start, height]
var _cam0 := Vector2.ZERO
var _fill_atlas := Vector2i.ZERO
var _beacons: Array[Dictionary] = []


func _ready() -> void:
	data = PlanetData.for_dock(GameState.location)  # saves at mars_dock keep working
	if data == null:
		data = load("res://planet/planets/mars.tres")
	_flag_boss = StringName("boss_%s_defeated" % data.boss.id)
	if GameState.get_flag(_flag_boss):
		GameState.claim_planet(data.id)  # saves from before claiming existed
	RenderingServer.set_default_clear_color(data.clear_color)
	_map = MapParser.parse(FileAccess.get_file_as_string(data.map_path))
	_build_background()
	_build_tiles()
	_build_pilot()
	_hud = PlanetHud.new()
	add_child(_hud)
	_hud.board_pressed.connect(_board)
	_hud.leave_requested.connect(_board)
	_hud.drop_requested.connect(_pilot.drop)
	_pilot.hp_changed.connect(func(hp: int) -> void: _hud.set_hp(hp, _pilot.max_hp))
	_hud.set_hp(_pilot.hp, _pilot.max_hp)
	_build_entities()
	_cam0 = _camera.get_screen_center_position()
	if Platform.has_signal(&"suspended"):
		Platform.connect(&"suspended", _hud.pause)


func _exit_tree() -> void:
	InputRouter.touch_move = Vector2.ZERO
	for a: StringName in [&"jump", &"attack", &"ability"]:
		InputRouter.set_action(a, false)


func _process(delta: float) -> void:
	_camera.offset.x = lerpf(_camera.offset.x, _pilot.facing * look_ahead, minf(delta * 3.0, 1.0))
	var c := _camera.get_screen_center_position()
	for b: Array in _bg:
		var f: float = b[1]
		var w: float = (b[0] as Sprite2D).texture.get_width()
		(b[0] as Sprite2D).position = Vector2(-fposmod(c.x * f, w) - w, b[2] - clampf((c.y - _cam0.y) * BG_Y, -24.0, 24.0) - b[3])


func _physics_process(_delta: float) -> void:
	var near := _pilot.global_position.distance_to(_ship_pos) < 44.0
	_hud.set_at_ship(near)
	if near and Input.is_action_just_pressed(&"jump"):
		_board()


func _board() -> void:
	if _leaving:
		return
	_leaving = true
	SaveService.save_game()
	if _claimed_now:  # boss beaten this visit: mission over
		await Monetization.mission_done()
	Scenes.go(get_tree(), Scenes.DOCK)


# ---------------------------------------------------------------- world

func _build_background() -> void:
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -20
	var sky := TextureRect.new()
	sky.texture = Art.texture(data.backdrop[0])
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky_layer.add_child(sky)
	add_child(sky_layer)
	var y0 := 156.0  # screen y of each layer's bottom at the start camera (just behind the horizon)
	for i in range(1, data.backdrop.size()):
		var id := data.backdrop[i]
		var layer := CanvasLayer.new()
		layer.layer = -20 + i
		var s := Sprite2D.new()
		s.modulate = data.tint
		s.texture = Art.texture(id)
		s.centered = false
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, s.texture.get_width() * 4, s.texture.get_height())
		layer.add_child(s)
		add_child(layer)
		_bg.append([s, float(Art.entry(id)["parallax"]), y0, float(s.texture.get_height())])
		y0 += 8.0


func _make_tileset() -> Dictionary:
	var json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://" + Art.entry(data.tileset_id)["atlas_json"]))
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)   # solid
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(1, 2)   # one-way ledges (pilot can drop through)
	var src := TileSetAtlasSource.new()
	src.texture = Art.texture(data.tileset_id)
	src.texture_region_size = Vector2i(T, T)
	var coords := {}
	for key: String in json["coords"]:
		var c := Vector2i(int(json["coords"][key][0]), int(json["coords"][key][1]))
		coords[key] = c
		src.create_tile(c)
	ts.add_source(src)
	var h := T / 2.0
	for key: String in coords:
		if key == "cave_wall_bg":
			continue
		var td := src.get_tile_data(coords[key], 0)
		td.add_collision_polygon(0 if not key.begins_with("oneway") else 1)
		var pts := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
		if key.begins_with("oneway"):
			pts = PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, -h + 4), Vector2(-h, -h + 4)])
			td.set_collision_polygon_one_way(1, 0, true)
		td.set_collision_polygon_points(0 if not key.begins_with("oneway") else 1, 0, pts)
	return {"set": ts, "coords": coords}


func _build_tiles() -> void:
	var made := _make_tileset()
	var coords: Dictionary = made["coords"]
	_fill_atlas = coords["fill_0"]
	var bg := TileMapLayer.new()
	bg.tile_set = made["set"]
	bg.z_index = -1
	add_child(bg)
	_walls.tile_set = made["set"]
	add_child(_walls)
	var size: Vector2i = _map.size
	for y in size.y:
		for x in size.x:
			var c := Vector2i(x, y)
			if _map.solid.has(c):
				_walls.set_cell(c, 0, coords[MapParser.tile_for(_map, c)])
			elif _map.oneway.has(c):
				_walls.set_cell(c, 0, coords[MapParser.oneway_key(_map, c)])
			elif MapParser.is_cave(_map, c):
				bg.set_cell(c, 0, coords["cave_wall_bg"])


func _build_pilot() -> void:
	_pilot = Pilot.new()
	_pilot.position = MapParser.foot(_map.markers["P"][0])
	_pilot.fall_limit = _map.size.y * T + 80.0
	_pilot.died.connect(_on_pilot_died)
	add_child(_pilot)
	_camera = Camera2D.new()
	_camera.position = Vector2(0, -14)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.0
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = _map.size.x * T
	_camera.limit_bottom = _map.size.y * T
	_pilot.add_child(_camera)
	_camera.reset_smoothing()


func _build_entities() -> void:
	var m: Dictionary = _map.markers
	for c: Vector2i in m.get("S", []):
		_ship_pos = MapParser.foot(c) + Vector2(0, -T)
		var pad := Art.sprite({&"p": &"landing_pad"})
		pad.position = Vector2(MapParser.foot(c).x, (c.y + 2) * T - 1)  # covers the floor tile row under the marker
		add_child(pad)
		var ship := Art.sprite({&"s": &"ship_parked"})
		ship.position = Vector2(pad.position.x, (c.y + 1) * T + 2.0)
		add_child(ship)
	for src: Dictionary in [data.enemies, data.hazards]:
		for glyph: String in src:
			for c: Vector2i in m.get(glyph, []):
				var e := PlanetData.make(src[glyph]) as Node2D
				e.position = MapParser.foot(c)
				add_child(e)
	var pickups := {"o": StringName("ore_" + data.material), "d": &"data_core", "M": data.module_art}
	for marker: String in pickups:
		for c: Vector2i in m.get(marker, []):
			var id := StringName("%s_%s_%d_%d" % [data.id, marker, c.x, c.y])
			if GameState.get_flag(Pickup.flag_for(id)):
				continue
			var p := Pickup.new()
			p.kind = pickups[marker]
			if marker == "M":
				p.ability = data.ability_id
			p.pid = id
			p.position = MapParser.centre(c)
			p.collected.connect(_on_pickup)
			add_child(p)
	for c: Vector2i in m.get("B", []):
		_make_beacon(c)
	for glyph: String in data.gates:
		for c: Vector2i in m.get(glyph, []):
			var fl := StringName("gate_%s_%s_%d_%d" % [data.id, glyph, c.x, c.y])
			if GameState.get_flag(fl):
				continue
			var look: Array = GATE_LOOK[glyph]
			var g := Hazard.new()
			g.sprite_id = look[0]
			g.hurts = look[1]
			g.modulate = look[2]
			g.ability = data.gates[glyph]
			g.box = Vector2(24, 48)
			g.solid = true
			g.position = MapParser.foot(c)
			g.opened.connect(_on_gate_opened.bind(fl))
			add_child(g)
	if GameState.get_flag(_flag_boss):
		return
	_lock_cells.assign(m.get("L", []))
	for c: Vector2i in m.get("T", []):
		var a := _make_area(MapParser.foot(c) + Vector2(0, -48), Vector2(T, 96), Vector2.ZERO)
		a.body_entered.connect(_on_arena_entered)
	for c: Vector2i in m.get("W", []):
		_boss = PlanetData.make(data.boss_script) as Boss
		_boss.data = data.boss
		_boss.target = _pilot
		_boss.position = MapParser.foot(c)
		_boss.hp_changed.connect(func(hp: int, mx: int) -> void: _hud.set_boss(hp, mx, _locked))
		_boss.defeated.connect(_on_boss_defeated)
		add_child(_boss)


func _make_area(pos: Vector2, size: Vector2, shape_offset: Vector2) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 8
	a.position = pos
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = shape_offset
	a.add_child(cs)
	add_child(a)
	return a


func _make_beacon(c: Vector2i) -> void:
	var a := _make_area(MapParser.foot(c), Vector2(20, 32), Vector2(0, -16))
	var s := Art.sprite({&"b": &"beacon"})
	s.stop()
	s.frame = 0
	a.add_child(s)
	a.body_entered.connect(func(b: Node2D) -> void:
		if b is Pilot and (b as Pilot).checkpoint != a.position:
			for other: Dictionary in _beacons:
				other.sprite.frame = 0
			s.frame = 1
			(b as Pilot).checkpoint = a.position
			SaveService.save_game()
			PlanetFx.sfx(&"sfx_pickup")
			_hud.banner("Checkpoint saved", 1.5))
	_beacons.append({"sprite": s})


# ---------------------------------------------------------------- events

func _on_pickup(kind: StringName) -> void:
	SaveService.save_game()
	if kind == data.module_art:
		_hud.banner(data.ability_text)


func _on_gate_opened(flag: StringName) -> void:
	GameState.set_flag(flag, true)
	SaveService.save_game()


func _set_lock(on: bool) -> void:
	_locked = on
	for c in _lock_cells:
		if on:
			_walls.set_cell(c, 0, _fill_atlas)
		else:
			_walls.erase_cell(c)


func _on_arena_entered(b: Node2D) -> void:
	if b is Pilot and is_instance_valid(_boss) and BossData.can_lock(_locked, GameState.get_flag(_flag_boss), _boss.is_dormant()):
		_set_lock(true)
		_boss.start()
		_hud.set_boss(_boss.hp, _boss.data.max_hp, true)


func _on_boss_defeated() -> void:
	GameState.add_rp(GameState.balance.rp_boss)
	GameState.set_flag(_flag_boss)
	GameState.claim_planet(data.id)
	_claimed_now = true
	_set_lock(false)
	_hud.set_boss(0, 1, false)
	_hud.banner("%s defeated: +%d RP" % [data.boss_name, GameState.balance.rp_boss], 4.0)
	SaveService.save_game()


func _on_pilot_died() -> void:
	if _locked and is_instance_valid(_boss) and not GameState.get_flag(_flag_boss):
		_set_lock(false)
		_boss.reset()
		_hud.set_boss(0, 1, false)
	_pilot.respawn()
