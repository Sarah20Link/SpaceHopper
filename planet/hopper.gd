class_name Hopper
extends CharacterBody2D
## Beetle that hops toward the pilot: crouches (telegraph), hops, rests. Hurts on contact. 2 hits.

@export var hp := 2
@export var sense := 160.0
@export var hop_speed := 70.0
@export var hop_velocity := -240.0
@export var crouch_time := 0.5
@export var rest_time := 0.9
@export var gravity := 900.0

var _t := 0.5
var _state := 0  ## 0 rest, 1 crouch, 2 air
var _dir := -1.0
var _pilot: Pilot
var _sense: Area2D
var _contact: Area2D
var _sprite: AnimatedSprite2D
var _hurt_left := 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2
	_add_shape(self, Vector2(20, 14), Vector2(0, -7))
	_sprite = Art.sprite({&"hop": &"hopper_hop", &"hurt": &"hopper_hurt"})
	_sprite.stop()
	add_child(_sprite)
	_contact = _area(Vector2(22, 14), Vector2(0, -8))
	_sense = _area(Vector2(sense * 2.0, 64.0), Vector2(0, -16))


func _area(size: Vector2, pos: Vector2) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 8
	_add_shape(a, size, pos)
	add_child(a)
	return a


func _add_shape(parent: Node, size: Vector2, pos: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = pos
	parent.add_child(cs)


func _physics_process(delta: float) -> void:
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	velocity.y = minf(velocity.y + gravity * delta, 400.0)
	if _state != 2:
		velocity.x = 0.0
	move_and_slide()
	for b: Node2D in _contact.get_overlapping_bodies():
		if b is Pilot:
			(b as Pilot).hurt(global_position.x)
	match _state:
		0:
			_t -= delta
			if _t <= 0.0:
				_pilot = null
				for b: Node2D in _sense.get_overlapping_bodies():
					if b is Pilot:
						_pilot = b as Pilot
				if _pilot != null:
					_dir = signf(_pilot.global_position.x - global_position.x)
					_dir = -1.0 if _dir == 0.0 else _dir
					_state = 1
					_t = crouch_time
		1:
			_t -= delta
			if _t <= 0.0:
				velocity = Vector2(_dir * hop_speed, hop_velocity)
				_state = 2
		2:
			if is_on_floor() and velocity.y >= 0.0:
				_state = 0
				_t = rest_time
	_sprite.flip_h = _dir > 0.0  # art faces left
	if _hurt_left > 0.0:
		_sprite.animation = &"hurt"
		return
	_sprite.animation = &"hop"
	var f := 0  # crouch
	if _state == 2:
		f = 1 if velocity.y < 0.0 else 2
	elif _state == 0 and _t > rest_time - 0.15:
		f = 3  # land
	_sprite.frame = f


func hit() -> void:
	hp -= 1
	PlanetFx.sfx(&"sfx_hit")
	if hp <= 0:
		PlanetFx.explode(get_parent(), global_position + Vector2(0, -8))
		queue_free()
		return
	_hurt_left = 0.15
