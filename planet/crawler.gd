class_name Crawler
extends CharacterBody2D
## Patrol enemy: walks +-patrol_range around its spawn, hurts the pilot on contact, 3 hits to kill.

@export var speed := 40.0
@export var hp := 3
@export var gravity := 900.0
@export var patrol_range := 48.0

var _origin_x := 0.0
var _dir := 1.0
var _contact: Area2D
var _sprite: AnimatedSprite2D
var _hurt_left := 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2
	_origin_x = position.x
	_add_shape(self, Vector2(22, 14), Vector2(0, -7))
	_sprite = Art.sprite({&"walk": &"crawler_walk", &"hurt": &"crawler_hurt"})
	add_child(_sprite)
	_contact = Area2D.new()
	_contact.collision_layer = 0
	_contact.collision_mask = 8
	_add_shape(_contact, Vector2(24, 14), Vector2(0, -8))
	add_child(_contact)


func _add_shape(parent: Node, size: Vector2, pos: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = pos
	parent.add_child(cs)


func _physics_process(delta: float) -> void:
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	velocity.x = _dir * speed
	velocity.y = minf(velocity.y + gravity * delta, 400.0)
	move_and_slide()
	if position.x > _origin_x + patrol_range:
		_dir = -1.0
	elif position.x < _origin_x - patrol_range:
		_dir = 1.0
	elif is_on_wall():
		_dir = get_wall_normal().x
	_sprite.flip_h = _dir > 0.0  # art faces left
	var want: StringName = &"hurt" if _hurt_left > 0.0 else &"walk"
	if _sprite.animation != want:
		_sprite.play(want)
	for b: Node2D in _contact.get_overlapping_bodies():
		if b is Pilot:
			(b as Pilot).hurt(global_position.x)


func hit() -> void:
	hp -= 1
	PlanetFx.sfx(&"sfx_hit")
	if hp <= 0:
		PlanetFx.explode(get_parent(), global_position + Vector2(0, -10))
		queue_free()
		return
	_hurt_left = 0.15
