class_name ThinIce
extends StaticBody2D
## One cell of thin ice (slab = top 7 px). Cracks when the pilot stands on it, breaks `crack_time` later
## (even if he steps off), comes back `respawn_time` after that. tick() holds the whole timing.

enum State { INTACT, CRACKING, BROKEN }

@export var crack_time := 0.6
@export var respawn_time := 3.0

var state := State.INTACT
var _t := 0.0
var _sensor: Area2D
var _sprite: AnimatedSprite2D
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 1
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 7)
	_shape.shape = r
	_shape.position = Vector2(0, -12.5)
	add_child(_shape)
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 8
	var cs := CollisionShape2D.new()
	var sr := RectangleShape2D.new()
	sr.size = Vector2(12, 4)
	cs.shape = sr
	cs.position = Vector2(0, -18)
	_sensor.add_child(cs)
	add_child(_sensor)
	_sprite = Art.sprite({&"i": &"thin_ice"})
	_sprite.stop()
	_sprite.position = Vector2(0, -8)  # art pivot is the cell centre
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	var stood := false
	for b: Node2D in _sensor.get_overlapping_bodies():
		stood = stood or b is Pilot
	tick(delta, stood)


func tick(delta: float, stood: bool) -> void:
	_t += delta
	match state:
		State.INTACT:
			if stood:
				state = State.CRACKING
				_t = 0.0
				_sound(&"sfx_ice_crack")
		State.CRACKING:
			if _t >= crack_time:
				state = State.BROKEN
				_t = 0.0
				_sound(&"sfx_freeze")
		State.BROKEN:
			if _t >= respawn_time:
				state = State.INTACT
	if _sprite != null:
		_sprite.frame = 3 if state == State.BROKEN else (0 if state == State.INTACT else (1 if _t < crack_time * 0.5 else 2))
		_sprite.modulate.a = 0.3 if state == State.BROKEN else 1.0
		_shape.set_deferred("disabled", state == State.BROKEN)


func _sound(id: StringName) -> void:
	if is_inside_tree():
		PlanetFx.sfx(id)
