class_name FrostDrone
extends CharacterBody2D
## Hovers (bobbing) at its spawn; when the pilot comes close it flashes for `aim_time`, then swoops along
## the locked line, then drifts back home. Two hits to kill.

enum State { HOVER, AIM, SWOOP, HOME }

@export var hp := 2
@export var sense := 120.0
@export var aim_time := 0.7
@export var swoop_speed := 170.0
@export var swoop_time := 0.8
@export var home_speed := 60.0
@export var cooldown := 1.5

var state := State.HOVER
var _origin := Vector2.ZERO
var _target: Node2D
var _t := 0.0
var _cd := 0.0
var _hurt_left := 0.0
var _dir := Vector2.LEFT
var _contact: Area2D
var _sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	_origin = position
	_add_shape(self, RectangleShape2D.new(), Vector2(18, 14))
	_contact = Area2D.new()
	_contact.collision_layer = 0
	_contact.collision_mask = 8
	_add_shape(_contact, RectangleShape2D.new(), Vector2(20, 16))
	add_child(_contact)
	var sensor := Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 8
	var c := CircleShape2D.new()
	c.radius = sense
	_add_shape(sensor, c, Vector2.ZERO)
	add_child(sensor)
	sensor.body_entered.connect(func(b: Node2D) -> void: _target = b if b is Pilot else _target)
	sensor.body_exited.connect(func(b: Node2D) -> void: _target = null if b == _target else _target)
	_sprite = Art.sprite({&"fly": &"frost_drone", &"hurt": &"frost_drone_hurt"})
	_sprite.position = Vector2(0, 0)
	add_child(_sprite)


func _add_shape(parent: Node, shape: Shape2D, size: Vector2) -> void:
	var cs := CollisionShape2D.new()
	if shape is RectangleShape2D:
		(shape as RectangleShape2D).size = size
	cs.shape = shape
	parent.add_child(cs)


func _physics_process(delta: float) -> void:
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	_cd = maxf(_cd - delta, 0.0)
	_t += delta
	match state:
		State.HOVER:
			velocity = (_origin + Vector2(0, sin(_t * 2.0) * 6.0) - position) * 4.0
			if _target != null and _cd <= 0.0:
				state = State.AIM
				_t = 0.0
		State.AIM:
			velocity = Vector2.ZERO
			if _target != null:
				_dir = (_target.global_position + Vector2(0, -12) - global_position).normalized()
			_sprite.modulate = Color(1.0, 0.55, 0.55) if int(_t * 12.0) % 2 == 0 else Color.WHITE
			if _t >= aim_time:
				_sprite.modulate = Color.WHITE
				state = State.SWOOP
				_t = 0.0
		State.SWOOP:
			velocity = _dir * swoop_speed
			if _t >= swoop_time:
				state = State.HOME
		State.HOME:
			velocity = (_origin - position).limit_length(home_speed)
			if position.distance_to(_origin) < 4.0:
				state = State.HOVER
				_cd = cooldown
				_t = 0.0
	move_and_slide()
	if state == State.SWOOP and get_slide_collision_count() > 0:
		state = State.HOME
	_sprite.flip_h = _dir.x > 0.0 if state != State.HOVER else _sprite.flip_h  # art faces left
	var want: StringName = &"hurt" if _hurt_left > 0.0 else &"fly"
	if _sprite.animation != want:
		_sprite.play(want)
	for b: Node2D in _contact.get_overlapping_bodies():
		if b is Pilot:
			(b as Pilot).hurt(global_position.x)


func hit() -> void:
	hp -= 1
	PlanetFx.sfx(&"sfx_hit")
	if hp <= 0:
		PlanetFx.explode(get_parent(), global_position)
		queue_free()
		return
	_hurt_left = 0.15
