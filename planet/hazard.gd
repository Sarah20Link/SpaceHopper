class_name Hazard
extends Area2D
## Heat vent / gate. Hurts the pilot (if `hurts`) until `ability` is owned. A solid gate blocks
## the way and opens (once, with a sound) when a pilot with the ability reaches it.

signal opened

var sprite_id: StringName = &"heat_vent"
var box := Vector2(10, 26)   ## hurt box, bottom-centre anchored
var solid := false
var ability: StringName = &"thermal_plating"
var hurts := true     ## false: a plain door (Ion door), harmless without the ability
var _body: StaticBody2D
var _sprite: AnimatedSprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = box
	cs.shape = r
	cs.position = Vector2(0, -box.y / 2.0)
	add_child(cs)
	_sprite = Art.sprite({&"a": sprite_id})
	add_child(_sprite)
	if solid:
		_body = StaticBody2D.new()
		_body.collision_layer = 1
		var bs := CollisionShape2D.new()
		var br := RectangleShape2D.new()
		br.size = Vector2(box.x - 8.0, box.y)
		bs.shape = br
		bs.position = Vector2(0, -box.y / 2.0)
		_body.add_child(bs)
		add_child(_body)


## True once the gate's ability is owned.
func harmless() -> bool:
	return GameState.has_ability(ability)


func open(silent := false) -> void:
	if _body == null:
		return
	_body.queue_free()
	_body = null
	set_deferred("monitoring", false)
	if not silent:
		PlanetFx.sfx(&"sfx_gate_open")
	opened.emit()
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.6)
	t.tween_callback(queue_free)


func _physics_process(_delta: float) -> void:
	var safe := harmless()
	if not solid:
		_sprite.modulate.a = 0.35 if safe else 1.0
	for b: Node2D in get_overlapping_bodies():
		if b is Pilot:
			if not safe:
				if hurts:
					(b as Pilot).hurt(global_position.x)
			elif solid and _body != null:
				open()
