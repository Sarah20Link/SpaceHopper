class_name Boss
extends CharacterBody2D
## Data-driven arena boss (numbers in BossData). Cycle: rest -> telegraph -> attack; a charge that
## hits a wall stuns it, and only then do bullets hurt. Phases switch the telegraph time and attacks.

signal hp_changed(hp: int, max_hp: int)
signal defeated

enum State { DORMANT, REST, TELEGRAPH, CHARGE, SLAM, STUN, DYING }

@export var data: BossData
@export var gravity := 900.0

var target: Node2D
var hp := 0
var spawn := Vector2.ZERO
var _state := State.DORMANT
var _t := 0.0
var _attack: StringName = &"charge"
var _cycle := 0
var _phase := 0
var _dir := -1.0
var _sprite: AnimatedSprite2D
var _contact: Area2D


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	spawn = position
	for parent: Node in [self, _contact_area()]:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(40, 34)
		cs.shape = r
		cs.position = Vector2(0, -17)
		parent.add_child(cs)
	_sprite = Art.sprite({&"idle": &"rust_warden_idle", &"telegraph": &"rust_warden_telegraph",
		&"charge": &"rust_warden_charge", &"stunned": &"rust_warden_stunned", &"hurt": &"rust_warden_hurt"})
	add_child(_sprite)
	reset()


func is_dormant() -> bool:
	return _state == State.DORMANT


func _contact_area() -> Area2D:
	_contact = Area2D.new()
	_contact.collision_layer = 0
	_contact.collision_mask = 8
	add_child(_contact)
	return _contact


func reset() -> void:
	position = spawn
	velocity = Vector2.ZERO
	hp = data.max_hp
	_phase = 0
	_cycle = 0
	_state = State.DORMANT
	_play(&"idle")
	hp_changed.emit(hp, data.max_hp)


func start() -> void:
	if _state == State.DORMANT:
		PlanetFx.sfx(&"sfx_boss_roar")
		_enter(State.REST, 1.0)


func _enter(s: State, t: float) -> void:
	_state = s
	_t = t


func _face_target() -> void:
	if target != null:
		_dir = signf(target.global_position.x - global_position.x)
		if _dir == 0.0:
			_dir = -1.0


func _physics_process(delta: float) -> void:
	if _state == State.DORMANT or _state == State.DYING:
		return
	_t -= delta
	velocity.y = minf(velocity.y + gravity * delta, 400.0)
	match _state:
		State.REST:
			velocity.x = 0.0
			_face_target()
			if _t <= 0.0:
				var attacks: Array = data.phases[_phase].attacks
				_attack = attacks[_cycle % attacks.size()]
				_cycle += 1
				_enter(State.TELEGRAPH, float(data.phases[_phase].telegraph))
				_play(&"telegraph")
		State.TELEGRAPH:
			velocity.x = 0.0
			_face_target()
			_sprite.modulate = Color(1.0, 0.55, 0.55) if int(_t * 12.0) % 2 == 0 else Color.WHITE
			if _t <= 0.0:
				_sprite.modulate = Color.WHITE
				if _attack == &"slam":
					velocity.y = -230.0
					_enter(State.SLAM, 0.15)
				else:
					_enter(State.CHARGE, 0.0)
					_play(&"charge")
		State.CHARGE:
			velocity.x = _dir * data.charge_speed
		State.SLAM:
			velocity.x = 0.0
			if _t <= 0.0 and is_on_floor():
				var rock := RollingRock.new()
				rock.dir = _dir
				rock.speed = data.rock_speed
				rock.life = data.rock_life
				rock.position = position + Vector2(_dir * 26.0, -8.0)
				get_parent().add_child(rock)
				PlanetFx.sfx(&"sfx_explode")
				_enter(State.REST, data.rest_time)
		State.STUN:
			velocity.x = 0.0
			if _t <= 0.0:
				_enter(State.REST, data.rest_time)
				_play(&"idle")
	move_and_slide()
	if _state == State.CHARGE and is_on_wall():
		_enter(State.STUN, data.stun_time)
		_play(&"stunned")
		PlanetFx.sfx(&"sfx_hit")
	_sprite.flip_h = _dir > 0.0  # art faces left
	if _state != State.STUN:
		for b: Node2D in _contact.get_overlapping_bodies():
			if b is Pilot:
				(b as Pilot).hurt(global_position.x)


func _play(anim: StringName) -> void:
	_sprite.play(anim)


## Blaster hit: only the stunned boss takes damage.
func hit() -> void:
	PlanetFx.sfx(&"sfx_hit")
	if _state != State.STUN:
		return
	hp -= 1
	hp_changed.emit(hp, data.max_hp)
	if hp <= 0:
		_die()
		return
	var p := data.phase_index(float(hp) / data.max_hp)
	if p > _phase:
		_phase = p
		PlanetFx.sfx(&"sfx_boss_roar")
	_sprite.modulate = Color(3, 3, 3)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func _die() -> void:
	_state = State.DYING
	collision_layer = 0
	remove_from_group("enemies")
	_sprite.modulate = Color.WHITE
	_play(&"hurt")
	for i in 4:
		get_tree().create_timer(0.2 * i).timeout.connect(func() -> void:
			PlanetFx.explode(get_parent(), global_position + Vector2(randf_range(-24, 24), randf_range(-40, -8)), 1.5))
	defeated.emit()
	get_tree().create_timer(0.9).timeout.connect(queue_free)
