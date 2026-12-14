class_name Bullet
extends Area2D
## Blaster shot: flies straight, hits world (layer 1) or enemies (layer 4).

var velocity := Vector2.ZERO
var _life := 1.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(6, 4)
	cs.shape = r
	add_child(cs)
	var v := ColorRect.new()
	v.size = Vector2(6, 4)
	v.position = -v.size / 2.0
	v.color = Color(1, 0.9, 0.3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	_life -= delta
	if _life <= 0.0:
		queue_free()


func _on_body(body: Node) -> void:
	if body.has_method("hit"):
		body.call("hit")
	queue_free()
