extends Node2D
## Greybox flight prototype: scrolling shooter used to compare two touch schemes.
## All tuning lives in the exports/constants below.

const MAIN_MENU := "res://ui/main_menu.tscn"
const SCREEN := Vector2(480, 270)

# Layers: 1 player, 2 hazards (asteroid/enemy), 3 player bullets, 4 enemy bullets.
const L_PLAYER := 1
const L_HAZARD := 2
const L_PBULLET := 4
const L_EBULLET := 8

@export var drag_sensitivity := 1.0
@export var key_speed := 140.0
@export var flight_duration := 90.0
@export var hull_max := 100.0
@export var shield_max := 50.0
@export var fire_interval := 0.25
@export var bullet_speed := 320.0
@export var asteroid_interval := 1.1
@export var asteroid_speed_min := 50.0
@export var asteroid_speed_max := 110.0
@export var asteroid_damage := 15.0
@export var weaver_interval := 3.5
@export var weaver_speed := 45.0
@export var weaver_amplitude := 50.0
@export var weaver_freq := 2.0
@export var weaver_hp := 2
@export var weaver_fire_interval := 1.6
@export var enemy_bullet_speed := 90.0
@export var enemy_bullet_damage := 10.0
@export var dash_distance := 70.0
@export var dash_time := 0.15
@export var invuln_time := 0.5
@export var dash_cooldown := 2.0
@export var double_tap_time := 0.3      ## max seconds between taps
@export var double_tap_distance := 24.0 ## max viewport px between taps
@export var rp_asteroid := 1
@export var rp_enemy := 3
@export var star_speeds: Array[float] = [15.0, 35.0, 70.0]
@export var stars_per_layer := 30

const SHIP_POLY := [Vector2(-12, -8), Vector2(12, 0), Vector2(-12, 8), Vector2(-7, 0)]
const SHIP_HIT := Vector2(14, 8)
const BACK_SIZE := Vector2(40, 40)
const OFFSCREEN_MARGIN := 30.0

var hull := 0.0
var shield := 0.0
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
var _drag_dir := Vector2.RIGHT
var _dash_requested := false
var _last_tap_time := -1.0
var _last_tap_pos := Vector2.ZERO

var _ship: Area2D
var _hud: Label
var _fps: Label
var _bar: ProgressBar
var _end: Label
var _retry: Button
var _back_end: Button
var _stars: Node2D


## Area2D with a velocity and a kind; reports overlaps upward via `hit`.
class Mover extends Area2D:
	signal hit(me: Mover, other: Area2D)
	var vel := Vector2.ZERO
	var kind := ""
	var hp := 1
	var age := 0.0
	var base_y := 0.0
	var fire_t := 0.0

	func _init() -> void:
		area_entered.connect(func(o: Area2D) -> void: hit.emit(self, o))


class StarField extends Node2D:
	var layers: Array = []  # each: {speed, pts: PackedVector2Array}

	func _process(delta: float) -> void:
		for l: Dictionary in layers:
			var pts: PackedVector2Array = l.pts
			for i in pts.size():
				pts[i].x -= l.speed * delta
				if pts[i].x < 0.0:
					pts[i] = Vector2(480.0, randf() * 270.0)
			l.pts = pts
		queue_redraw()

	func _draw() -> void:
		for l: Dictionary in layers:
			var b := clampf(l.speed / 80.0, 0.2, 1.0)
			for p: Vector2 in l.pts:
				draw_rect(Rect2(p, Vector2.ONE * (1.0 if b < 0.5 else 2.0)), Color(b, b, b))


func _ready() -> void:
	hull = hull_max
	shield = shield_max
	_build_stars()
	_build_ship()
	_build_hud()


func _build_stars() -> void:
	_stars = StarField.new()
	for s in star_speeds:
		var pts := PackedVector2Array()
		for i in stars_per_layer:
			pts.append(Vector2(randf() * SCREEN.x, randf() * SCREEN.y))
		_stars.layers.append({"speed": s, "pts": pts})
	add_child(_stars)


func _build_ship() -> void:
	_ship = Area2D.new()
	_ship.collision_layer = L_PLAYER
	_ship.collision_mask = 0
	_ship.position = Vector2(60, SCREEN.y / 2)
	var vis := Polygon2D.new()
	vis.polygon = PackedVector2Array(SHIP_POLY)
	vis.color = Color(0.6, 0.9, 1.0)
	_ship.add_child(vis)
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
	var back := Button.new()
	back.text = "<"
	back.size = BACK_SIZE
	back.pressed.connect(_go_menu)
	layer.add_child(back)
	_hud = _label(layer, Vector2(46, 2))
	_fps = _label(layer, Vector2(SCREEN.x - 40, 2))
	_bar = ProgressBar.new()
	_bar.position = Vector2(46, 26)
	_bar.size = Vector2(160, 8)
	_bar.max_value = flight_duration
	_bar.show_percentage = false
	layer.add_child(_bar)
	_end = _label(layer, Vector2(0, 100))
	_end.size = Vector2(SCREEN.x, 30)
	_end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end.add_theme_font_size_override("font_size", 20)
	_end.hide()
	_retry = Button.new()
	_retry.text = "Retry"
	_retry.position = Vector2(SCREEN.x / 2 - 30, 140)
	_retry.size = Vector2(60, 30)
	_retry.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_retry.hide()
	layer.add_child(_retry)
	_back_end = Button.new()
	_back_end.text = "Back"
	_back_end.position = Vector2(SCREEN.x / 2 - 30, 176)
	_back_end.size = Vector2(60, 30)
	_back_end.pressed.connect(_go_menu)
	_back_end.hide()
	layer.add_child(_back_end)


func _label(parent: Node, pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", 10)
	parent.add_child(l)
	return l


func _go_menu() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)


func _input(event: InputEvent) -> void:
	if (event is InputEventScreenDrag or event is InputEventScreenTouch) and Rect2(Vector2.ZERO, BACK_SIZE).has_point(event.position):
		return
	if event is InputEventScreenDrag:
		InputRouter.add_drag(event.relative)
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
	_move_ship(delta)
	_auto_fire(delta)
	_spawn(delta)
	for n in get_children():
		if n is Mover:
			_step_mover(n, delta)
	_update_hud()
	if elapsed >= flight_duration:
		_finish("arrived", "Arrived")


func _move_ship(delta: float) -> void:
	var p := _ship.position
	if dash_left > 0.0:
		dash_left -= delta
		p += dash_vel * delta
	else:
		p += InputRouter.move() * key_speed * delta
		p += InputRouter.take_drag_delta() * drag_sensitivity
		if (Input.is_action_just_pressed("special") or _dash_requested) and dash_cd <= 0.0:
			var dir := InputRouter.move()
			if dir == Vector2.ZERO:
				dir = _drag_dir
			dash_vel = dir.normalized() * dash_distance / dash_time
			dash_left = dash_time
			dash_cd = dash_cooldown
			invuln = invuln_time
	_dash_requested = false
	_ship.position = p.clamp(Vector2(SHIP_HIT.x, SHIP_HIT.y), SCREEN - SHIP_HIT)
	_ship.modulate.a = 0.5 if invuln > 0.0 else 1.0


func _auto_fire(delta: float) -> void:
	fire_cd -= delta
	if fire_cd <= 0.0:
		fire_cd = fire_interval
		_mover("pbullet", _ship.position + Vector2(14, 0), Vector2(bullet_speed, 0), Vector2(6, 2), L_PBULLET, L_HAZARD, Color.YELLOW)


func _spawn(delta: float) -> void:
	asteroid_cd -= delta
	if asteroid_cd <= 0.0:
		asteroid_cd = asteroid_interval * randf_range(0.6, 1.4)
		var r := randf_range(6.0, 12.0)
		var a := _mover("asteroid", Vector2(SCREEN.x + 20, randf_range(r, SCREEN.y - r)), Vector2(-randf_range(asteroid_speed_min, asteroid_speed_max), 0), Vector2(r, r) * 1.6, L_HAZARD, L_PLAYER, Color(0.5, 0.45, 0.4), r)
		a.hp = 1
	weaver_cd -= delta
	if weaver_cd <= 0.0:
		weaver_cd = weaver_interval
		var y := randf_range(weaver_amplitude + 20, SCREEN.y - weaver_amplitude - 20)
		var w := _mover("weaver", Vector2(SCREEN.x + 20, y), Vector2(-weaver_speed, 0), Vector2(14, 10), L_HAZARD, L_PLAYER, Color(1.0, 0.4, 0.4), 9.0)
		w.hp = weaver_hp
		w.base_y = y


## Builds a Mover with a greybox visual (box, or round when radius > 0) and its own collision shape.
func _mover(kind: String, pos: Vector2, vel: Vector2, hit_size: Vector2, layer: int, mask: int, color: Color, radius := 0.0) -> Mover:
	var m := Mover.new()
	m.kind = kind
	m.position = pos
	m.vel = vel
	m.collision_layer = layer
	m.collision_mask = mask
	var vis := Polygon2D.new()
	vis.color = color
	var half := hit_size * 0.5 * (1.3 if radius > 0.0 else 1.0)
	if radius > 0.0:
		var pts := PackedVector2Array()
		for i in 8:
			pts.append(Vector2.from_angle(TAU * i / 8.0) * radius)
		vis.polygon = pts
	else:
		vis.polygon = PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	m.add_child(vis)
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
			_mover("ebullet", m.position, dir * enemy_bullet_speed, Vector2(5, 5), L_EBULLET, L_PLAYER, Color.ORANGE, 3.0)
	if not Rect2(-Vector2.ONE * OFFSCREEN_MARGIN, SCREEN + Vector2.ONE * OFFSCREEN_MARGIN * 2.0).has_point(m.position):
		m.queue_free()


func _on_hit(me: Mover, other: Area2D) -> void:
	if state != "flying" or me.is_queued_for_deletion():
		return
	match me.kind:
		"pbullet":
			if other is Mover and not other.is_queued_for_deletion():
				me.queue_free()
				other.hp -= 1
				if other.hp <= 0:
					other.queue_free()
					rp += rp_asteroid if other.kind == "asteroid" else rp_enemy
		"asteroid", "weaver", "ebullet":
			if other == _ship:
				if me.kind != "weaver":
					me.queue_free()
				_damage(asteroid_damage if me.kind != "ebullet" else enemy_bullet_damage)


func _damage(dmg: float) -> void:
	if invuln > 0.0:
		return
	var r := FlightDamage.apply(shield, hull, dmg)
	shield = r.x
	hull = r.y
	if hull <= 0.0:
		_finish("towed", "Towed back")


func _finish(new_state: String, text: String) -> void:
	state = new_state
	_end.text = text
	_end.show()
	_retry.visible = new_state == "towed"
	_back_end.show()
	_update_hud()


func _update_hud() -> void:
	_hud.text = "Hull %d  Shield %d  RP %d" % [ceili(hull), ceili(shield), rp]
	_bar.value = elapsed
	_fps.text = "%d fps" % Engine.get_frames_per_second()
