class_name RollingRock
extends CharacterBody2D
## Slow rock thrown by the Warden's ground slam. Rolls along the floor; jump over it.

var dir := 1.0
var speed := 70.0
var life := 6.0
var _contact := Area2D.new()


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	for parent: Node in [self, _contact]:
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 7.0 if parent == self else 8.0
		cs.shape = c
		parent.add_child(cs)
	_contact.collision_layer = 0
	_contact.collision_mask = 8
	add_child(_contact)


func _physics_process(delta: float) -> void:
	life -= delta
	velocity = Vector2(dir * speed, minf(velocity.y + 900.0 * delta, 400.0))
	move_and_slide()
	rotation += dir * speed / 7.0 * delta
	queue_redraw()
	for b: Node2D in _contact.get_overlapping_bodies():
		if b is Pilot:
			(b as Pilot).hurt(global_position.x)
	if life <= 0.0 or is_on_wall():
		PlanetFx.explode(get_parent(), global_position, 0.6)
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 7.0, Color("8a3b22"))
	draw_circle(Vector2(-2, -2), 4.0, Color("b5532e"))
	draw_circle(Vector2(3, 2), 2.0, Color("4a1f1a"))
