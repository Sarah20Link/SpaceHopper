class_name FreezingWater
extends Area2D
## One cell of freezing water: hurts the pilot while he is inside. `deep` = body tile (below the surface row).

@export var deep := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 16)
	cs.shape = r
	cs.position = Vector2(0, -8)
	add_child(cs)
	var s := Art.sprite({&"w": &"freezing_water_body" if deep else &"freezing_water_surface"})
	s.position = Vector2(0, -8)  # art pivot is the cell centre
	add_child(s)
	body_entered.connect(func(b: Node2D) -> void:
		if b is Pilot:
			PlanetFx.sfx(&"sfx_freeze"))


func _physics_process(_delta: float) -> void:
	for b: Node2D in get_overlapping_bodies():
		if b is Pilot:
			(b as Pilot).hurt(global_position.x)
