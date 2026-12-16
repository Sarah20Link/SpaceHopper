class_name Flight
extends Node2D
## Production flight: drag + auto-fire + double-tap dash. Route data from flight/routes/.

const BASE := Vector2(480, 270)  ## design viewport; taller/wider windows expand it
# Layers: 1 player, 2 hazards (asteroid/enemy), 3 player bullets, 4 enemy bullets.
const L_PLAYER := 1
const L_HAZARD := 2
const L_PBULLET := 4
const L_EBULLET := 8

@export var key_speed := 140.0
@export var bullet_speed := 320.0
@export var asteroid_speed_min := 50.0
@export var asteroid_speed_max := 110.0
@export var weaver_speed := 45.0
@export var weaver_amplitude := 50.0
@export var weaver_freq := 2.0
@export var weaver_hp := 20.0
@export var weaver_fire_interval := 1.6
@export var enemy_bullet_speed := 90.0
@export var enemy_bullet_damage := 10.0
@export var dash_distance := 70.0
@export var dash_time := 0.15
@export var invuln_time := 0.5
@export var dash_cooldown := 2.0
@export var double_tap_time := 0.3
@export var double_tap_distance := 24.0
@export var spread_angle := 0.2
@export var hole_pull_radius := 90.0
@export var hole_pull_speed := 80.0  ## px/s at the core; falls to 0 at the ring (ship speed is 140)
@export var hole_core_radius := 10.0
@export var hole_damage := 20.0
@export var hole_speed := 14.0
@export var end_card_time := 2.5

## Per asteroid size (small, medium, large): sprite id, hit box, hp, collision damage.
const ASTEROIDS := [
	[&"asteroid_s", 12.0, 10.0, 10.0],
	[&"asteroid_m", 20.0, 20.0, 15.0],
	[&"asteroid_l", 28.0, 30.0, 20.0],
]
const SHIP_HIT := Vector2(30, 14)
const MARGIN := 30.0
const PAUSE_SIZE := Vector2(28, 28)
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const DARK_A := Color("5e1c7a")
const DARK_B := Color("2c1549")

var screen := BASE  ## visible size, read once in _ready (ponytail: no live resize; rotation is locked)
var route: RouteData
var dest: StringName = &"phobos_dock"
var hull := 0.0
var hull_max := 1.0
var shield_max := 0.0
var rp := 0
var elapsed := 0.0
var state := "flying"  # flying | arrived | towed
var invuln := 0.0
var dash_cd := 0.0
var dash_left := 0.0
var dash_vel := Vector2.ZERO
var fire_cd := 0.0
var asteroid_cd := 1.0
var weaver_cd := 4.0
var dark_cd := 6.0
var stats: Dictionary
var gs: Node  ## GameState; injectable for tests
var _router: Node  ## autoloads are looked up by path so this script also compiles under -s
var _drag_dir := Vector2.RIGHT
var _dash_requested := false
var _last_tap_time := -1.0
var _last_tap_pos := Vector2.ZERO
var _ship: Area2D
var _in_dark := false
const DARK_TINT := Color(0.78, 0.6, 1.0)
var _hull_bar: ProgressBar
var _shield_bar: ProgressBar
var _rp_label: Label
var _prog: ProgressBar
var _pause_btn: Button
var _pause_menu: Control
var _card: PanelContainer
var _card_label: Label
var _offer_btn: Button  # optional arrival-bonus ad
var _go_btn: Button  # only shown with the offer; otherwise the card closes by itself
var _zones: Array[DarkZone] = []
var _holes: Array[BlackHole] = []
var hole_cd := 5.0


## Area2D with a velocity and a kind; reports overlaps upward via `hit`.
class Mover extends Area2D:
	signal hit(me: Mover, other: Area2D)
	var vel := Vector2.ZERO
	var kind := ""
	var hp := 1.0
	var dmg := 0.0
	var size_idx := 0
	var age := 0.0
	var base_y := 0.0
	var fire_t := 0.0

	func _init() -> void:
		area_entered.connect(func(o: Area2D) -> void: hit.emit(self, o))


## Three tiled copies of a 480px texture scrolling left (covers wide phones, up to 960px of view).
class Scroller extends Node2D:
	var speed := 10.0

	func _process(delta: float) -> void:
		for s in get_children():
			s.position.x -= speed * delta
			if s.position.x <= -480.0:
				s.position.x += 1440.0


## Organic dithered blob of dark matter (overlapping circles), palette colours only.
class DarkZone extends Node2D:
	var size := Vector2(140, 100)
	var vel := Vector2(-12, 0)
	var circles: Array[Vector3] = []  ## x, y, radius
	var _t := 0.0
	var _y0 := 0.0

	func _init() -> void:
		for i in 6:
			var r := randf_range(22.0, 36.0)
			circles.append(Vector3(randf_range(r, size.x - r), randf_range(r, size.y - r), r))

	func _ready() -> void:
		_y0 = position.y

	## True inside the dense core of any circle.
	func contains(p: Vector2) -> bool:
		var q := p - position
		for c in circles:
			if q.distance_to(Vector2(c.x, c.y)) < c.z * 0.75:
				return true
		return false

	func _process(delta: float) -> void:
		_t += delta
		position.x += vel.x * delta
		position.y = _y0 + sin(_t * 0.4) * 6.0

	func _draw() -> void:
		for iy in int(size.y / 2):
			for ix in int(size.x / 2):
				var p := Vector2(ix * 2 + 1, iy * 2 + 1)
				var d := 0.0
				for c in circles:
					d = maxf(d, 1.0 - p.distance_to(Vector2(c.x, c.y)) / c.z)
				if d * 1.6 > (BAYER[(iy % 4) * 4 + ix % 4] + 0.5) / 16.0:
					draw_rect(Rect2(ix * 2, iy * 2, 2, 2), DARK_A if d > 0.45 and (ix + iy) % 3 else DARK_B)


## Slow-drifting gravity well: dark core, dotted pull ring.
class BlackHole extends Node2D:
	var radius := 90.0
	var core := 10.0
	var vel := Vector2(-14, 0)
	var _t := 0.0
	var _y0 := 0.0

	func _ready() -> void:
		_y0 = position.y

	func _process(delta: float) -> void:
		_t += delta
		position.x += vel.x * delta
		position.y = _y0 + sin(_t * 0.5) * 12.0
		queue_redraw()

	func _draw() -> void:
		for i in 4:  # rings contract toward the core
			var r := radius * (1.0 - fposmod(_t * 0.4 + i * 0.25, 1.0))
			draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(Color("8a3fb8"), 0.15 + 0.5 * (1.0 - r / radius)), 1.0)
		draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(Color("8a3fb8"), 0.35), 1.0)
		draw_circle(Vector2.ZERO, core + 4.0, DARK_A)
		draw_circle(Vector2.ZERO, core, Color.BLACK)


## Pull velocity on a ship at `ship` from a hole at `hole`: toward the core, 0 outside the ring.
static func hole_pull(ship: Vector2, hole: Vector2, radius: float, speed: float) -> Vector2:
	var d := ship.distance_to(hole)
	if d >= radius or d < 0.001:
		return Vector2.ZERO
	return (hole - ship) / d * speed * (1.0 - d / radius)


## Total RP added to the wallet: collected RP, plus the bonus only on arrival.
## Ship position kept fully inside the screen.
static func clamp_ship(p: Vector2, hit: Vector2, area: Vector2) -> Vector2:
	return p.clamp(hit * 0.5, area - hit * 0.5)


static func payout(collected: int, bonus: int, arrived: bool) -> int:
	return collected + (bonus if arrived else 0)


func _ready() -> void:
	screen = get_viewport().get_visible_rect().size
	gs = get_node("/root/GameState")
	_router = get_node("/root/InputRouter")
	if not gs.in_progress:
		gs.new_game()
	var p := Scenes.payload
	route = RouteData.load_route(p.get("route", &"safe"))
	dest = RouteData.dest_for(gs.location, p.get("to"))
	stats = gs.ship_stats()
	hull_max = stats.hull_max
	hull = hull_max
	shield_max = stats.shield_max
	_build_background()
	_build_ship()
	_build_hud()
	var plat := get_node("/root/Platform")
	if plat.has_signal(&"suspended"):
		plat.connect(&"suspended", _pause)


func _build_background() -> void:
	for pair: Array in [[&"space_far", 12.0], [&"space_nebula", 30.0]]:
		var sc := Scroller.new()
		sc.speed = pair[1]
		for i in 3:
			var s := Sprite2D.new()
			s.texture = Art.texture(pair[0])
			s.centered = false
			s.position.x = i * 480.0
			s.scale.y = maxf(screen.y / BASE.y, 1.0)  # stretch vertically to cover tall screens
			if pair[0] == &"space_nebula":
				s.modulate.a = 0.35  # ponytail: dimmed at runtime; a sparser gameplay nebula sheet from the Artist would be cleaner
			sc.add_child(s)
		add_child(sc)


func _build_ship() -> void:
	_ship = Area2D.new()
	_ship.collision_layer = L_PLAYER
	_ship.collision_mask = 0
	_ship.position = Vector2(60, screen.y / 2)
	var spr := Art.sprite({&"fly": gs.ship_art(false)})
	spr.modulate = Color.WHITE.lerp(stats.paint_color, 0.25)  # ponytail: light tint; real paint = palette-swapped stripe layer later
	_ship.add_child(spr)
	_ship.add_child(_shape(SHIP_HIT))
	add_child(_ship)


func _shape(size: Vector2) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	return cs


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var sa: Rect2 = get_node("/root/Platform").safe_area()
	var hud := Control.new()
	hud.position = sa.position
	hud.size = sa.size
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	_pause_btn = Button.new()
	_pause_btn.icon = Art.texture(&"icon_pause")
	_pause_btn.size = PAUSE_SIZE
	_pause_btn.position = Vector2(2, 2)
	_pause_btn.pressed.connect(_pause)
	hud.add_child(_pause_btn)
	_hull_bar = _bar(hud, &"icon_hull", Vector2(34, 2), hull_max, Color("4aa84a"))
	_shield_bar = _bar(hud, &"icon_shield", Vector2(34, 22), shield_max, Color("29bddb"))
	var rp_icon := TextureRect.new()
	rp_icon.texture = Art.texture(&"icon_rp")
	rp_icon.position = Vector2(sa.size.x - 70, 2)
	hud.add_child(rp_icon)
	_rp_label = Label.new()
	_rp_label.position = Vector2(sa.size.x - 50, 2)
	_rp_label.add_theme_font_size_override("font_size", 10)
	hud.add_child(_rp_label)
	_prog = ProgressBar.new()
	_prog.position = Vector2(sa.size.x / 2 - 100, sa.size.y - 10)
	_prog.size = Vector2(200, 6)
	_prog.max_value = route.duration
	_prog.show_percentage = false
	hud.add_child(_prog)
	var dest_label := Label.new()
	dest_label.text = RouteData.DOCK_NAMES[dest]
	dest_label.position = Vector2(sa.size.x / 2 + 104, sa.size.y - 15)
	dest_label.add_theme_font_size_override("font_size", 10)
	hud.add_child(dest_label)
	_pause_menu = _popup(hud, sa.size)
	var box := _pause_menu.get_child(0)
	for pair: Array in [["Resume", _resume], ["Abort", func() -> void: _finish(false)]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(90, 28)
		b.pressed.connect(pair[1])
		box.add_child(b)
	_pause_menu.hide()
	_card = _popup(hud, sa.size)
	_card_label = Label.new()
	_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.get_child(0).add_child(_card_label)
	_offer_btn = Button.new()
	_offer_btn.text = ("Double the RP bonus" if gs.ad_free else "Watch a short ad: double this flight's RP bonus")
	_offer_btn.pressed.connect(_offer)
	_go_btn = Button.new()
	_go_btn.text = "Continue"
	for b: Button in [_offer_btn, _go_btn]:
		b.custom_minimum_size.y = 28
		b.hide()
		_card.get_child(0).add_child(b)
	_card.hide()
	_update_hud()


func _bar(parent: Control, icon: StringName, pos: Vector2, max_v: float, color: Color) -> ProgressBar:
	var t := TextureRect.new()
	t.texture = Art.texture(icon)
	t.position = pos
	parent.add_child(t)
	var b := ProgressBar.new()
	b.position = pos + Vector2(20, 5)
	b.custom_minimum_size = Vector2(90, 6)
	b.size = Vector2(90, 6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	b.add_theme_stylebox_override("fill", fill)
	b.max_value = maxf(max_v, 1.0)
	b.show_percentage = false
	parent.add_child(b)
	b.size = Vector2(90, 6)  # after add_child: the theme's default height otherwise wins
	return b


## Centered panel with a VBox as its only child; keeps running while the tree is paused.
func _popup(parent: Control, area: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.add_child(VBoxContainer.new())
	p.position = area / 2 - Vector2(90, 50)
	p.custom_minimum_size = Vector2(180, 0)
	parent.add_child(p)
	return p


func _pause() -> void:
	if state == "flying":
		get_tree().paused = true
		_pause_menu.show()


func _resume() -> void:
	get_tree().paused = false
	_pause_menu.hide()


func _input(event: InputEvent) -> void:
	if (event is InputEventScreenDrag or event is InputEventScreenTouch) \
			and Rect2(_pause_btn.get_global_position(), PAUSE_SIZE).has_point(event.position):
		return
	if event is InputEventScreenDrag:
		_router.add_drag(event.relative)
		if event.relative.length() > 0.5:
			_drag_dir = event.relative.normalized()
	elif event is InputEventScreenTouch and event.pressed:
		var now := Time.get_ticks_msec() / 1000.0
		if now - _last_tap_time <= double_tap_time and event.position.distance_to(_last_tap_pos) <= double_tap_distance:
			_dash_requested = true
			_last_tap_time = -1.0
		else:
			_last_tap_time = now
			_last_tap_pos = event.position


func _physics_process(delta: float) -> void:
	if state != "flying":
		return
	elapsed += delta
	invuln = maxf(invuln - delta, 0.0)
	dash_cd = maxf(dash_cd - delta, 0.0)
	_update_dark(delta)
	_move_ship(delta)
	_update_holes(delta)
	_auto_fire(delta)
	_spawn(delta)
	for n in get_children():
		if n is Mover:
			_step_mover(n, delta)
	_update_hud()
	if elapsed >= route.duration:
		_finish(true)


func _update_dark(delta: float) -> void:
	_in_dark = false
	for z in _zones.duplicate():
		if z.position.x + z.size.x < -MARGIN:
			_zones.erase(z)
			z.queue_free()
		elif z.contains(_ship.position):
			_in_dark = true
	if _in_dark:
		gs.shield = maxf(gs.shield - route.dark_drain * delta, 0.0)
	var tint := DARK_TINT if _in_dark else Color.WHITE  # tells the player the cloud is acting on them
	_ship.modulate = Color(tint, _ship.modulate.a)


func _update_holes(delta: float) -> void:
	for h in _holes.duplicate():
		if h.position.x + h.radius < -MARGIN:
			_holes.erase(h)
			h.queue_free()
			continue
		_ship.position = clamp_ship(_ship.position + hole_pull(_ship.position, h.position, h.radius, hole_pull_speed) * delta, SHIP_HIT, screen)
		if _ship.position.distance_to(h.position) < h.core + SHIP_HIT.y * 0.5:
			if invuln <= 0.0:
				take_damage(hole_damage)
				invuln = invuln_time  # one hit per touch, not one per frame


func _move_ship(delta: float) -> void:
	var p := _ship.position
	if dash_left > 0.0:
		dash_left -= delta
		p += dash_vel * delta
	else:
		var slow := route.dark_slow if _in_dark else 1.0
		p += _router.move() * key_speed * stats.speed_mult * delta * slow
		p += _router.take_drag_delta() * stats.handling_mult * slow
		if (Input.is_action_just_pressed("special") or _dash_requested) and dash_cd <= 0.0:
			var dir: Vector2 = _router.move()
			if dir == Vector2.ZERO:
				dir = _drag_dir
			dash_vel = dir.normalized() * dash_distance / dash_time
			dash_left = dash_time
			dash_cd = dash_cooldown
			invuln = invuln_time
			_sfx(&"sfx_dash")
	_dash_requested = false
	_ship.position = clamp_ship(p, SHIP_HIT, screen)
	_ship.modulate.a = 0.5 if invuln > 0.0 else 1.0


func _auto_fire(delta: float) -> void:
	fire_cd -= delta
	if fire_cd > 0.0:
		return
	fire_cd = stats.fire_interval
	var angles := [-spread_angle, 0.0, spread_angle] if stats.pattern == &"spread" else [0.0]
	for a: float in angles:
		var b := _mover("pbullet", _ship.position + Vector2(24, 0), Vector2(bullet_speed, 0).rotated(a), Vector2(8, 4), L_PBULLET, L_HAZARD, &"bullet_player")
		b.dmg = stats.damage
	_sfx(&"sfx_shoot")


func _spawn(delta: float) -> void:
	asteroid_cd -= delta
	if asteroid_cd <= 0.0:
		asteroid_cd = route.asteroid_interval * randf_range(0.6, 1.4)
		var idx := _pick_size()
		_asteroid(idx, Vector2(screen.x + 20, randf_range(16.0, screen.y - 16.0)),
				Vector2(-randf_range(asteroid_speed_min, asteroid_speed_max), 0))
	if route.weaver_interval > 0.0:
		weaver_cd -= delta
		if weaver_cd <= 0.0:
			weaver_cd = route.weaver_interval
			var y := randf_range(weaver_amplitude + 20, screen.y - weaver_amplitude - 20)
			var w := _mover("weaver", Vector2(screen.x + 20, y), Vector2(-weaver_speed, 0), Vector2(22, 18), L_HAZARD, L_PLAYER, &"weaver")
			w.hp = weaver_hp
			w.dmg = enemy_bullet_damage
			w.base_y = y
	if route.black_hole:
		hole_cd -= delta
		if hole_cd <= 0.0:
			hole_cd = route.black_interval
			var h := BlackHole.new()
			h.radius = hole_pull_radius
			h.core = hole_core_radius
			h.vel = Vector2(-hole_speed, 0)
			h.position = Vector2(screen.x + hole_pull_radius, randf_range(hole_pull_radius * 0.5, screen.y - hole_pull_radius * 0.5))
			add_child(h)
			_holes.append(h)
	if route.dark_matter:
		dark_cd -= delta
		if dark_cd <= 0.0:
			dark_cd = route.dark_interval
			var z := DarkZone.new()
			z.position = Vector2(screen.x + 10, randf_range(0.0, screen.y - z.size.y))
			add_child(z)
			_zones.append(z)


func _pick_size() -> int:
	var r := randf() * (route.asteroid_weights[0] + route.asteroid_weights[1] + route.asteroid_weights[2])
	return 0 if r < route.asteroid_weights[0] else (1 if r < route.asteroid_weights[0] + route.asteroid_weights[1] else 2)


func _asteroid(idx: int, pos: Vector2, vel: Vector2) -> void:
	var a: Array = ASTEROIDS[idx]
	var m := _mover("asteroid", pos, vel, Vector2(a[1], a[1]), L_HAZARD, L_PLAYER, a[0])
	m.hp = a[2]
	m.dmg = a[3]
	m.size_idx = idx
	var spr: AnimatedSprite2D = m.get_child(0)
	spr.stop()
	spr.frame = randi() % 2


## Mover with a sprite (by manifest id) and its own collision shape node.
func _mover(kind: String, pos: Vector2, vel: Vector2, hit_size: Vector2, layer: int, mask: int, sprite_id: StringName) -> Mover:
	var m := Mover.new()
	m.kind = kind
	m.position = pos
	m.vel = vel
	m.collision_layer = layer
	m.collision_mask = mask
	var spr := Art.sprite({&"a": sprite_id})
	# weaver art already faces left (manifest "faces"), toward the player.
	m.add_child(spr)
	m.add_child(_shape(hit_size))
	m.hit.connect(_on_hit)
	add_child(m)
	return m


func _step_mover(m: Mover, delta: float) -> void:
	m.age += delta
	m.position += m.vel * delta
	if m.kind == "weaver":
		m.position.y = m.base_y + sin(m.age * weaver_freq) * weaver_amplitude
		m.fire_t += delta
		if m.fire_t >= weaver_fire_interval:
			m.fire_t = 0.0
			var dir := (_ship.position - m.position).normalized()
			var b := _mover("ebullet", m.position, dir * enemy_bullet_speed, Vector2(6, 6), L_EBULLET, L_PLAYER, &"bullet_enemy")
			b.dmg = enemy_bullet_damage
			_sfx(&"sfx_enemy_shoot")
	if not Rect2(-Vector2.ONE * MARGIN, screen + Vector2.ONE * MARGIN * 2.0).has_point(m.position):
		m.queue_free()


func _on_hit(me: Mover, other: Area2D) -> void:
	if state != "flying" or me.is_queued_for_deletion():
		return
	match me.kind:
		"pbullet":
			if other is Mover and not other.is_queued_for_deletion():
				if stats.pattern != &"pierce":  # spore lance shots pass through
					me.queue_free()
				other.hp -= me.dmg
				if other.hp > 0.0:
					_sfx(&"sfx_hit")
				else:
					_destroy(other, true)
		"asteroid", "weaver", "ebullet":
			if other == _ship:
				if me.kind != "weaver":
					_destroy(me, false) if me.kind == "asteroid" else me.queue_free()
				take_damage(me.dmg)


## Remove an enemy/asteroid with an explosion; shot ones pay RP and big asteroids split.
func _destroy(m: Mover, shot: bool) -> void:
	m.queue_free()
	_explode(m.position)
	if m.kind == "asteroid":
		if shot and m.size_idx > 0:
			for dy in [-25.0, 25.0]:
				_asteroid.call_deferred(m.size_idx - 1, m.position, m.vel + Vector2(0, dy))
		elif shot:
			rp += gs.balance.rp_asteroid
	elif shot:
		rp += gs.balance.rp_enemy


func _explode(pos: Vector2) -> void:
	var e := Art.sprite({&"a": &"explosion"}, [&"a"])
	e.position = pos
	e.animation_finished.connect(e.queue_free)
	add_child(e)
	_sfx(&"sfx_explode")


func take_damage(dmg: float) -> void:
	if invuln > 0.0 or state != "flying":
		return
	var r := FlightDamage.apply(gs.shield, hull, dmg)
	gs.shield = r.x
	hull = r.y
	_sfx(&"sfx_hit")
	if hull <= 0.0:
		_finish(false)


func _finish(arrived: bool) -> void:
	if state != "flying":
		return
	state = "arrived" if arrived else "towed"
	get_tree().paused = false
	_pause_menu.hide()
	var bonus: int = gs.balance.rp_arrival_bonus
	gs.add_rp(payout(rp, bonus, arrived))
	var from := RouteData.safe_dock(gs.location)
	if arrived:
		gs.location = dest
		_sfx(&"sfx_arrive")
		_card_label.text = _arrived_text(bonus)
	else:
		_card_label.text = "Towed back to %s\nRP kept  +%d\nArrival bonus lost" % [RouteData.DOCK_NAMES[from], rp]
	get_node("/root/SaveService").save_game()
	_card.show()
	_update_hud()
	if arrived and Monetization.can_offer(&"arrival"):
		_offer_btn.show()  # optional: wait for Continue instead of the timer, nothing is lost by skipping
		_go_btn.show()
		await _go_btn.pressed
	else:
		await get_tree().create_timer(end_card_time).timeout
	if arrived:
		await Monetization.mission_done()
	Scenes.go(get_tree(), Scenes.DOCK)


func _arrived_text(bonus: int) -> String:
	return "Arrived at %s\nRP collected  +%d\nArrival bonus  +%d\nTotal  +%d" % [RouteData.DOCK_NAMES[dest], rp, bonus, rp + bonus]


func _offer() -> void:
	_offer_btn.disabled = true
	Monetization.reward_granted.connect(_on_reward, CONNECT_ONE_SHOT)
	Monetization.show_rewarded(&"arrival")


func _on_reward(kind: StringName) -> void:
	if kind != &"arrival":
		return
	var bonus: int = gs.balance.rp_arrival_bonus
	gs.add_rp(bonus * (gs.balance.ad_arrival_mult - 1))
	_card_label.text = _arrived_text(bonus * gs.balance.ad_arrival_mult)
	_offer_btn.hide()
	get_node("/root/SaveService").save_game()


func _update_hud() -> void:
	_hull_bar.value = hull
	_shield_bar.value = gs.shield
	_rp_label.text = str(rp)
	_prog.value = elapsed



func _sfx(id: StringName) -> void:
	if is_inside_tree():  # tests call take_damage on a detached Flight
		Art.play(self, id)
