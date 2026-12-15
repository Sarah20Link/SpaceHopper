class_name IceSpike
extends Area2D
## Spike from the Glacier Maw's rain. Origin = the floor spot: a shadow shows it for `warn` seconds,
## then the spike drops from `fall_height` above and hurts the pilot it touches.

var warn := 1.0
var fall_height := 200.0
var fall_speed := 360.0

var _t := 0.0
var _sprite: AnimatedSprite2D
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8
	monitoring = false
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(6, 14)
	_shape.shape = r
	add_child(_shape)
	_sprite = Art.sprite({&"s": &"ice_spike"})  # pivot = centre, points down
	_sprite.visible = false
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < warn:
		queue_redraw()
		return
	monitoring = true
	_sprite.visible = true
	var y := -fall_height + (_t - warn) * fall_speed
	if y >= -8.0:  # tip reached the floor
		PlanetFx.puff(get_parent(), global_position + Vector2(0, -6))
		queue_free()
		return
	_sprite.position.y = y
	_shape.position.y = y
	for b: Node2D in get_overlapping_bodies():
		if b is Pilot:
			(b as Pilot).hurt(global_position.x)
	queue_redraw()


func _draw() -> void:
	if _t < warn:  # shadow that grows and flashes as the drop nears
		var k := _t / warn
		draw_rect(Rect2(-4.0 - 6.0 * k, -3.0, 8.0 + 12.0 * k, 3.0), Color(0.55, 0.85, 1.0, 0.35 + 0.5 * k) if int(_t * 10.0) % 2 == 0 else Color(0.05, 0.1, 0.2, 0.7))
