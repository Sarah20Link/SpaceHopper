class_name PlanetFx
extends RefCounted
## One-shot sound and explosion helpers. Both outlive the node that calls them.


static func sfx(id: StringName) -> void:
	Art.play((Engine.get_main_loop() as SceneTree).root, id)


static func explode(parent: Node, pos: Vector2, scale := 1.0) -> void:
	var s := Art.sprite({&"boom": &"explosion"}, [&"boom"])
	s.position = pos
	s.scale = Vector2.ONE * scale
	s.z_index = 10
	s.animation_finished.connect(s.queue_free)
	parent.add_child(s)
	sfx(&"sfx_explode")


## Small grey burst (the explosion sprite, shrunk), silent.
static func puff(parent: Node, pos: Vector2) -> void:
	var s := Art.sprite({&"boom": &"explosion"}, [&"boom"])
	s.position = pos
	s.scale = Vector2.ONE * 0.3
	s.modulate = Color(0.8, 0.8, 0.8, 0.7)
	s.z_index = 10
	s.animation_finished.connect(s.queue_free)
	parent.add_child(s)
