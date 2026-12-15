class_name IceBeetle
extends Crawler
## Crawler on ice: it slides on its plate, so it overshoots the turn instead of stopping on a coin.

@export var slide := 70.0  ## px/s^2 toward the walking speed; low = long slide

var _vx := 0.0


func _init() -> void:
	speed = 50.0
	patrol_range = 40.0


func _ready() -> void:
	super()
	_sprite.queue_free()
	_sprite = Art.sprite({&"walk": &"ice_beetle_walk", &"hurt": &"ice_beetle_hurt"})
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	_vx = move_toward(_vx, _dir * speed, slide * delta)
	velocity = Vector2(_vx, minf(velocity.y + gravity * delta, 400.0))
	move_and_slide()
	if position.x > _origin_x + patrol_range:
		_dir = -1.0
	elif position.x < _origin_x - patrol_range:
		_dir = 1.0
	elif is_on_wall():
		_dir = get_wall_normal().x
		_vx = 0.0
	_sprite.flip_h = _dir > 0.0  # art faces left
	var want: StringName = &"hurt" if _hurt_left > 0.0 else &"walk"
	if _sprite.animation != want:
		_sprite.play(want)
	for b: Node2D in _contact.get_overlapping_bodies():
		if b is Pilot:
			(b as Pilot).hurt(global_position.x)
