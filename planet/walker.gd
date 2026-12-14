class_name Walker
extends CharacterBody2D
## Dummy patrol enemy: dies after 3 hits, hurts the pilot on contact.

@export var speed := 40.0
@export var hp := 3
@export var gravity := 900.0

var patrol_min := 0.0
var patrol_max := 0.0
var _dir := 1.0
var _contact: Area2D


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 3
	_add_shape(self, Vector2(14, 14), Vector2(0, -7))
	var v := ColorRect.new()
	v.size = Vector2(16, 16)
	v.position = Vector2(-8, -16)
	v.color = Color(0.85, 0.3, 0.3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	_contact = Area2D.new()
	_contact.collision_layer = 0
	_contact.collision_mask = 8
	_add_shape(_contact, Vector2(16, 16), Vector2(0, -8))
	add_child(_contact)


func _add_shape(parent: Node, size: Vector2, pos: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = pos
	parent.add_child(cs)


func _physics_process(delta: float) -> void:
	velocity.x = _dir * speed
	velocity.y = minf(velocity.y + gravity * delta, 400.0)
	move_and_slide()
	if global_position.x > patrol_max:
		_dir = -1.0
	elif global_position.x < patrol_min:
		_dir = 1.0
	elif is_on_wall():
		_dir = get_wall_normal().x
	for b: Node2D in _contact.get_overlapping_bodies():
		if b is Pilot:
			(b as Pilot).hurt(global_position.x)


func hit() -> void:
	hp -= 1
	if hp <= 0:
		queue_free()
		return
	modulate = Color(3, 3, 3)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.12)
