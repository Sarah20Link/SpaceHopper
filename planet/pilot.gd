class_name Pilot
extends CharacterBody2D
## On-foot pilot. Reads InputRouter.move() and the jump/attack/ability actions.

signal hp_changed(hp: int)
signal died

@export_group("Movement")
@export var max_speed := 110.0
@export var accel := 900.0
@export var decel := 1200.0
@export var air_control := 0.7        ## accel multiplier in the air
@export var gravity := 900.0
@export var max_fall_speed := 380.0
@export var jump_velocity := -330.0
@export var air_jumps := 1            ## extra mid-air jumps, reset on landing
@export var double_jump_velocity := -280.0
@export var jump_cut := 0.45          ## vy multiplier when jump released early
@export var coyote_time := 0.1
@export var jump_buffer := 0.12
@export var drop_time := 0.25         ## ignore one-way platforms this long
@export var down_threshold := 0.6     ## stick y that counts as "down"
@export_group("Dash")
@export var dash_speed := 280.0
@export var dash_duration := 0.14
@export var dash_cooldown := 0.6
@export_group("Combat")
@export var bullet_speed := 300.0
@export var fire_cooldown := 0.25
@export var aim_half_angle_deg := 15.0
@export var aim_range := 220.0
@export var invuln_time := 0.8
@export var stun_time := 0.2
@export var knockback := Vector2(160, -140)

const ONE_WAY := 2

var max_hp := 5
var hp := 5
var facing := 1.0
var checkpoint := Vector2.ZERO
var fall_limit := 620.0

var _assist := JumpAssist.new()
var _jump_was := false
var _on_one_way := false
var _drop_left := 0.0
var _dash_left := 0.0
var _dash_cd := 0.0
var _dash_dir := 1.0
var _fire_cd := 0.0
var _invuln := 0.0
var _stun := 0.0
var _sprite: AnimatedSprite2D
var _shoot_left := 0.0
var _muzzle := Vector2(10, -15)  ## from the manifest muzzle point, relative to the feet


func _ready() -> void:
	collision_layer = 8
	collision_mask = 3
	max_hp = GameState.balance.pilot_max_hp
	hp = max_hp
	checkpoint = global_position
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(10, 24)
	cs.shape = r
	cs.position = Vector2(0, -12)
	add_child(cs)
	_sprite = Art.sprite({&"idle": &"pilot_idle", &"run": &"pilot_run", &"jump": &"pilot_jump",
		&"shoot": &"pilot_shoot", &"hurt": &"pilot_hurt"})
	add_child(_sprite)
	var m: Array = Art.entry(&"pilot_shoot")["muzzle"]
	var pv: Array = Art.entry(&"pilot_shoot")["pivot"]
	_muzzle = Vector2(m[0] - pv[0], m[1] - pv[1])
	hp_changed.emit(hp)


func _physics_process(delta: float) -> void:
	_assist.coyote_time = coyote_time
	_assist.buffer_time = jump_buffer
	_assist.air_jumps = air_jumps
	var dir := InputRouter.move()
	var jump_held := Input.is_action_pressed("jump")
	var jump_edge := jump_held and not _jump_was
	var jump_released := _jump_was and not jump_held
	_jump_was = jump_held
	var down := dir.y > down_threshold or Input.is_action_pressed("move_down")
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_fire_cd = maxf(_fire_cd - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	_stun = maxf(_stun - delta, 0.0)
	_shoot_left = maxf(_shoot_left - delta, 0.0)
	_sprite.modulate.a = 0.4 if _invuln > 0.0 and int(_invuln * 20.0) % 2 == 0 else 1.0
	if _drop_left > 0.0:
		_drop_left -= delta
		if _drop_left <= 0.0:
			collision_mask |= ONE_WAY

	if absf(dir.x) > 0.01:
		facing = signf(dir.x)

	if Input.is_action_just_pressed("ability") and _dash_cd <= 0.0 and _stun <= 0.0:
		_dash_left = dash_duration
		_dash_cd = dash_cooldown
		_dash_dir = facing
		PlanetFx.sfx(&"sfx_dash")

	if _dash_left > 0.0:
		_dash_left -= delta
		velocity = Vector2(_dash_dir * dash_speed, 0.0)
	else:
		if _stun <= 0.0:
			var rate := accel if absf(dir.x) > 0.01 else decel
			if not is_on_floor():
				rate *= air_control
			velocity.x = move_toward(velocity.x, dir.x * max_speed, rate * delta)
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
		var want_jump := jump_edge
		if jump_edge and down and _on_one_way:
			drop()
			want_jump = false
		if _assist.tick(delta, is_on_floor(), want_jump):
			velocity.y = double_jump_velocity if _assist.air_jumped else jump_velocity
			PlanetFx.sfx(&"sfx_jump")
			if _assist.air_jumped:
				PlanetFx.puff(get_parent(), position)
				_sprite.play(&"jump")
		if jump_released and velocity.y < 0.0:
			velocity.y *= jump_cut

	if Input.is_action_pressed("attack") and _fire_cd <= 0.0:
		_fire_cd = fire_cooldown
		_shoot()

	move_and_slide()
	_animate()
	_on_one_way = false
	if is_on_floor():
		for i in get_slide_collision_count():
			var c := get_slide_collision(i).get_collider() as CollisionObject2D
			if c != null and (c.collision_layer & ONE_WAY) != 0:
				_on_one_way = true
	if global_position.y > fall_limit:
		_lose_hp(1)


## Drop through the one-way platform we stand on (also called by touch swipe-down).
func drop() -> void:
	if _on_one_way:
		collision_mask &= ~ONE_WAY
		_drop_left = drop_time
		global_position.y += 2.0


func hurt(from_x: float) -> void:
	if _invuln > 0.0:
		return
	_invuln = invuln_time
	_stun = stun_time
	_dash_left = 0.0
	velocity = Vector2(signf(global_position.x - from_x) * knockback.x, knockback.y)
	_lose_hp(1)


func _lose_hp(n: int) -> void:
	hp = maxi(hp - n, 0)
	hp_changed.emit(hp)
	PlanetFx.sfx(&"sfx_hurt")
	if hp <= 0:
		died.emit()
	elif global_position.y > fall_limit:
		global_position = checkpoint
		velocity = Vector2.ZERO


## Back to full HP at the checkpoint (the level calls this after `died`; nothing is lost).
func respawn() -> void:
	hp = max_hp
	global_position = checkpoint
	velocity = Vector2.ZERO
	_invuln = invuln_time
	hp_changed.emit(hp)


func _animate() -> void:
	_sprite.flip_h = facing < 0.0
	var anim: StringName = &"idle"
	if _stun > 0.0:
		anim = &"hurt"
	elif _shoot_left > 0.0:
		anim = &"shoot"
	elif not is_on_floor():
		anim = &"jump"
	elif absf(velocity.x) > 10.0:
		anim = &"run"
	if anim == &"jump":
		_sprite.animation = anim
		_sprite.stop()
		_sprite.frame = 0 if velocity.y < -60.0 else (1 if velocity.y < 60.0 else 2)
	elif _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)


func _shoot() -> void:
	_shoot_left = 0.2
	PlanetFx.sfx(&"sfx_shoot")
	var dir := Vector2(facing, 0.0)
	var origin := global_position + Vector2(_muzzle.x * facing, _muzzle.y)
	var best := aim_range
	for e: Node2D in get_tree().get_nodes_in_group("enemies"):
		var to := e.global_position + Vector2(0, -12) - origin
		var d := to.length()
		if d < best and signf(to.x) == facing and absf(rad_to_deg(Vector2(facing, 0.0).angle_to(to))) <= aim_half_angle_deg:
			best = d
			dir = to / d
	var b := Bullet.new()
	b.velocity = dir * bullet_speed
	b.position = origin - get_parent().global_position
	get_parent().add_child(b)
