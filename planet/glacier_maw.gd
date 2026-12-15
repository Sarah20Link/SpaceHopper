class_name GlacierMaw
extends Boss
## Glacier Maw. Lives under the arena floor. Bite: a rumble and dust mark the pilot's spot for the telegraph
## time, then it rises and bites (hurts), then stays up exposed (State.STUN: only now do bullets hurt) and
## sinks again. Phase 2 also rains ice spikes (shadows first). Numbers in glacier_maw.tres.

const BITE := Boss.State.CHARGE   ## hurts the pilot
const SINK := Boss.State.SLAM
const SPIKE_X := [-88.0, -44.0, 0.0, 44.0, 88.0]  ## around the pilot, so standing still gets hit

@export var half_width := 300.0  ## burrow range either side of the spawn
@export var bite_time := 0.45
@export var sink_time := 0.4
@export var spike_fall := 200.0

var _puff := 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 0
	collision_mask = 0
	spawn = position
	for parent: Node in [self, _contact_area()]:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(36, 52)
		cs.shape = r
		cs.position = Vector2(0, -26)
		parent.add_child(cs)
	_sprite = Art.sprite({&"idle": &"glacier_maw_idle", &"telegraph": &"glacier_maw_telegraph",
		&"attack": &"glacier_maw_attack", &"burrow": &"glacier_maw_burrow", &"hurt": &"glacier_maw_hurt"},
		[&"burrow", &"attack"])
	add_child(_sprite)
	reset()


func reset() -> void:
	super()
	_sprite.visible = false
	collision_layer = 0
	for c in get_children():
		if c is IceSpike:
			c.queue_free()
	queue_redraw()


func start() -> void:
	if _state == State.DORMANT:
		PlanetFx.sfx(&"sfx_boss_roar_maw")
		_enter(State.REST, 1.2)


func _physics_process(delta: float) -> void:
	if _state == State.DORMANT or _state == State.DYING:
		return
	_t -= delta
	match _state:
		State.REST:
			if _t <= 0.0:
				var attacks: Array = data.phases[_phase].attacks
				_attack = attacks[_cycle % attacks.size()]
				_cycle += 1
				_enter(State.TELEGRAPH, float(data.phases[_phase].telegraph))
				if _attack == &"spikes":
					_rain()
				else:
					global_position.x = clampf(target.global_position.x, spawn.x - half_width, spawn.x + half_width)
					PlanetFx.sfx(&"sfx_ice_crack")
		State.TELEGRAPH:
			_puff -= delta
			if _puff <= 0.0 and _attack == &"bite":
				_puff = 0.18
				PlanetFx.puff(get_parent(), global_position + Vector2(randf_range(-16.0, 16.0), -2.0))
			queue_redraw()
			if _t <= 0.0:
				if _attack == &"spikes":
					_enter(State.REST, data.rest_time)
				else:
					_sprite.visible = true
					_play(&"attack")
					PlanetFx.sfx(&"sfx_hit")
					_enter(BITE, bite_time)
					queue_redraw()
		BITE:
			if _t <= 0.0:
				_play(&"idle")
				collision_layer = 4  # exposed: bullets count now
				_enter(State.STUN, data.stun_time)
		State.STUN:
			if _t <= 0.0:
				collision_layer = 0
				_play(&"burrow")
				_enter(SINK, sink_time)
		SINK:
			if _t <= 0.0:
				_sprite.visible = false
				_enter(State.REST, data.rest_time)
	if _state == BITE:
		for b: Node2D in _contact.get_overlapping_bodies():
			if b is Pilot:
				(b as Pilot).hurt(global_position.x)


func _rain() -> void:
	PlanetFx.sfx(&"sfx_ice_crack")
	for dx: float in SPIKE_X:
		var s := IceSpike.new()
		s.top_level = true
		s.warn = float(data.phases[_phase].telegraph)
		s.fall_height = spike_fall
		add_child(s)
		s.global_position = Vector2(clampf(target.global_position.x + dx, spawn.x - half_width, spawn.x + half_width), spawn.y)


func _die() -> void:
	_sprite.visible = true
	for c in get_children():
		if c is IceSpike:
			c.queue_free()
	super()


func _draw() -> void:
	if _state == State.TELEGRAPH and _attack == &"bite":  # rumble mark where it will rise
		var on := int(_t * 10.0) % 2 == 0
		draw_rect(Rect2(-22, -3, 44, 3), Color(0.8, 0.95, 1.0, 0.8) if on else Color(0.3, 0.45, 0.6, 0.8))
