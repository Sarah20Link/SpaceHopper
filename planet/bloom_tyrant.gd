class_name BloomTyrant
extends Boss
## Final boss, rooted at the arena's far side. Only the flower head takes damage (shoot it from the
## low platforms). Cycle: rest -> glowing telegraph -> attack. Phase 1: spore volley. Phase 2: bigger
## volley plus a low vine sweep along the floor (jump it, or stand on a platform).

@export var spores_p1 := 3
@export var spores_p2 := 5
@export var spore_gap := 0.3          ## seconds between spores of one volley
@export var spore_spread := 44.0      ## px between landing points
@export var vine_speed := 130.0

var _anim_t := 0.0
var _head: Head


## The weak point: a body on the bullet layer that forwards hits to the boss.
class Head extends StaticBody2D:
	signal struck
	func hit() -> void:
		struck.emit()


## Low vine that crawls left along the floor from the boss. Hurts on contact.
class Vine extends Area2D:
	var speed := 130.0
	var life := 5.0
	func _ready() -> void:
		add_to_group("spore_shots")
		collision_layer = 0
		collision_mask = 8
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(88, 10)
		cs.shape = r
		cs.position = Vector2(-48, 2)
		add_child(cs)
		add_child(Art.sprite({&"v": &"vine_sweep"}))
	func _physics_process(delta: float) -> void:
		position.x -= speed * delta
		life -= delta
		if life <= 0.0:
			queue_free()
		for b: Node2D in get_overlapping_bodies():
			if b is Pilot:
				(b as Pilot).hurt(global_position.x)


func _ready() -> void:
	collision_layer = 4  # bullets stop on the stem but only the head hurts it
	collision_mask = 0
	_add_shape(self, Vector2(44, 36), Vector2(0, -18))
	_head = Head.new()
	_head.collision_layer = 4
	_head.position = Vector2(-10, -31)  # the auto-aim point is 12 px above this, i.e. the head centre
	_head.add_to_group("enemies")
	_head.struck.connect(_on_head_hit)
	_add_shape(_head, Vector2(26, 30), Vector2(0, -12))
	add_child(_head)
	_sprite = Art.sprite({&"idle": &"bloom_tyrant_idle", &"telegraph": &"bloom_tyrant_telegraph",
		&"volley": &"bloom_tyrant_volley", &"sweep": &"bloom_tyrant_sweep", &"hurt": &"bloom_tyrant_hurt"})
	add_child(_sprite)
	_contact_area()
	_add_shape(_contact, Vector2(44, 36), Vector2(0, -18))
	_add_shape(_contact, Vector2(26, 30), Vector2(-10, -43))
	reset()


func _add_shape(parent: Node, size: Vector2, pos: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = pos
	parent.add_child(cs)


func reset() -> void:
	for n in get_tree().get_nodes_in_group("spore_shots"):
		n.queue_free()
	hp = data.max_hp
	_phase = 0
	_cycle = 0
	_state = State.DORMANT
	_head.collision_layer = 4
	_sprite.modulate = Color.WHITE
	_play(&"idle")
	queue_redraw()
	hp_changed.emit(hp, data.max_hp)


func start() -> void:
	if _state == State.DORMANT:
		PlanetFx.sfx(&"sfx_boss_roar_tyrant")
		_enter(State.REST, 1.2)


func _physics_process(delta: float) -> void:
	if _state == State.DORMANT or _state == State.DYING:
		return
	_t -= delta
	_anim_t -= delta
	if _state == State.REST:
		if _anim_t <= 0.0:
			_play(&"idle")
		if _t <= 0.0:
			var attacks: Array = data.phases[_phase].attacks
			_attack = attacks[_cycle % attacks.size()]
			_cycle += 1
			_enter(State.TELEGRAPH, float(data.phases[_phase].telegraph))
			_play(&"telegraph")
	elif _state == State.TELEGRAPH:
		_sprite.modulate = Color(1.5, 1.8, 0.7) if int(_t * 12.0) % 2 == 0 else Color.WHITE
		queue_redraw()
		if _t <= 0.0:
			_sprite.modulate = Color.WHITE
			_fire()
			queue_redraw()
	if _state != State.DYING:
		for b: Node2D in _contact.get_overlapping_bodies():
			if b is Pilot:
				(b as Pilot).hurt(global_position.x)


func _fire() -> void:
	var rest := data.rest_time
	if _attack == &"sweep":
		_play(&"sweep")
		var v := Vine.new()
		v.speed = vine_speed
		v.position = position + Vector2(-20, -7)
		get_parent().add_child(v)
		PlanetFx.sfx(&"sfx_spore_puff")
	else:
		_play(&"volley")
		var n := spores_p2 if _phase > 0 else spores_p1
		for i in n:
			get_tree().create_timer(spore_gap * i).timeout.connect(_spore.bind(i, n))
		rest += spore_gap * n
	_anim_t = 0.7
	_enter(State.REST, rest)


## One spore of a volley, aimed at the pilot's position now, fanned out by index.
func _spore(i: int, n: int) -> void:
	if (_state != State.REST and _state != State.TELEGRAPH) or target == null:
		return
	var to := target.global_position + Vector2((i - (n - 1) / 2.0) * spore_spread, -8)
	SporeShot.lob(get_parent(), global_position + Vector2(-11, -45), to, 110.0, 200.0)
	PlanetFx.sfx(&"sfx_spore_puff")


func _draw() -> void:
	if _state == State.TELEGRAPH and _attack == &"sweep":  # floor warning: the vine is coming
		draw_rect(Rect2(-560, -3, 540, 3), Color(1.0, 0.9, 0.3, 0.8 if int(_t * 12.0) % 2 == 0 else 0.3))


## Bullets that hit the stem just spark.
func hit() -> void:
	PlanetFx.sfx(&"sfx_hit")


func _on_head_hit() -> void:
	PlanetFx.sfx(&"sfx_hit")
	if _state == State.DORMANT or _state == State.DYING:
		return
	hp -= 1
	hp_changed.emit(hp, data.max_hp)
	if hp <= 0:
		_die()
		return
	var p := data.phase_index(float(hp) / data.max_hp)
	if p > _phase:
		_phase = p
		PlanetFx.sfx(&"sfx_boss_roar_tyrant")
	_sprite.modulate = Color(3, 3, 3)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func _die() -> void:
	_state = State.DYING
	_head.set_deferred("collision_layer", 0)
	for n in get_tree().get_nodes_in_group("spore_shots"):
		n.queue_free()
	_sprite.modulate = Color.WHITE
	_play(&"hurt")
	queue_redraw()
	for i in 4:
		get_tree().create_timer(0.2 * i).timeout.connect(func() -> void:
			PlanetFx.explode(get_parent(), global_position + Vector2(randf_range(-24, 12), randf_range(-56, -8)), 1.5))
	defeated.emit()
	get_tree().create_timer(0.9).timeout.connect(queue_free)


func _play(anim: StringName) -> void:
	if _sprite.animation != anim:
		_sprite.play(anim)
