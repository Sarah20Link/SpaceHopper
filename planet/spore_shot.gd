class_name SporeShot
extends Area2D
## Slow arcing spore lobbed by spitters and the Bloom Tyrant. Hurts the pilot, bursts on walls.

var velocity := Vector2.ZERO
var arc_g := 260.0
var life := 5.0


## Lob a spore from `from` so it lands on `to`; flight time follows the distance (slow), clamped.
static func lob(parent: Node, from: Vector2, to: Vector2, speed: float, g: float) -> SporeShot:
	var s := SporeShot.new()
	var t := clampf(absf(to.x - from.x) / speed, 0.9, 2.4)
	s.arc_g = g
	s.velocity = Vector2((to.x - from.x) / t, (to.y - from.y - 0.5 * g * t * t) / t)
	s.position = from
	parent.add_child(s)
	return s


func _ready() -> void:
	add_to_group("spore_shots")
	collision_layer = 0
	collision_mask = 1 | 8
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	cs.shape = c
	add_child(cs)
	add_child(Art.sprite({&"s": &"spore"}))
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	velocity.y += arc_g * delta
	position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body(b: Node2D) -> void:
	if b is Pilot:
		(b as Pilot).hurt(global_position.x)
	PlanetFx.puff(get_parent(), global_position)
	PlanetFx.sfx(&"sfx_spore_puff")
	queue_free()
