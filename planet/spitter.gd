class_name Spitter
extends CharacterBody2D
## Stationary plant: when the pilot is in range it inhales (telegraph) then lobs a slow spore arc. 3 hits.

@export var hp := 3
@export var sense := 176.0
@export var rest_time := 1.8
@export var telegraph := 0.8
@export var spore_speed := 100.0

var _t := 1.0
var _telegraphing := false
var _hurt_left := 0.0
var _dir := -1.0
var _pilot: Pilot
var _sense: Area2D
var _contact: Area2D
var _sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2
	_add_shape(self, Vector2(20, 24), Vector2(0, -12))
	_sprite = Art.sprite({&"idle": &"spitter_idle", &"spit": &"spitter_spit", &"hurt": &"spitter_hurt"})
	add_child(_sprite)
	_contact = _area(Vector2(22, 24), Vector2(0, -12))
	var c := CircleShape2D.new()
	c.radius = sense
	_sense = _area(Vector2.ONE, Vector2.ZERO)
	(_sense.get_child(0) as CollisionShape2D).shape = c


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
	velocity.y = minf(velocity.y + 900.0 * delta, 400.0)
	move_and_slide()
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	for b: Node2D in _contact.get_overlapping_bodies():
		if b is Pilot:
			(b as Pilot).hurt(global_position.x)
	_pilot = null
	for b: Node2D in _sense.get_overlapping_bodies():
		if b is Pilot:
			_pilot = b as Pilot
	if _pilot != null:
		_dir = signf(_pilot.global_position.x - global_position.x)
		if _dir == 0.0:
			_dir = -1.0
	_sprite.flip_h = _dir > 0.0  # art faces left
	if _hurt_left > 0.0:
		_play(&"hurt")
	elif _telegraphing:
		_play(&"spit")
		_sprite.stop()
		_sprite.frame = 0
		_sprite.modulate = Color(1.5, 1.7, 0.8) if int(_t * 12.0) % 2 == 0 else Color.WHITE
	else:
		_play(&"idle")
		_sprite.modulate = Color.WHITE
	if _pilot == null and not _telegraphing:
		return
	_t -= delta
	if _t > 0.0:
		return
	if _telegraphing:
		_telegraphing = false
		_t = rest_time
		_sprite.modulate = Color.WHITE
		if _pilot != null:
			SporeShot.lob(get_parent(), global_position + Vector2(_dir * 15.0, -20.0), _pilot.global_position + Vector2(0, -8), spore_speed, 300.0)
			PlanetFx.sfx(&"sfx_spore_puff")
	else:
		_telegraphing = true
		_t = telegraph


func _play(anim: StringName) -> void:
	if _sprite.animation != anim or (not _sprite.is_playing() and anim != &"spit"):
		_sprite.play(anim)


func hit() -> void:
	hp -= 1
	PlanetFx.sfx(&"sfx_hit")
	if hp <= 0:
		PlanetFx.explode(get_parent(), global_position + Vector2(0, -10))
		queue_free()
		return
	_hurt_left = 0.15
