class_name PlanetFx
extends RefCounted
## One-shot sound and explosion helpers. Both outlive the node that calls them.


static func sfx(id: StringName) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = Art.sfx(id)
	p.volume_db = linear_to_db(maxf(float(GameState.settings.get("sfx_volume", 1.0)), 0.0001))
	p.finished.connect(p.queue_free)
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	p.play()


static func explode(parent: Node, pos: Vector2, scale := 1.0) -> void:
	var s := Art.sprite({&"boom": &"explosion"}, [&"boom"])
	s.position = pos
	s.scale = Vector2.ONE * scale
	s.z_index = 10
	s.animation_finished.connect(s.queue_free)
	parent.add_child(s)
	sfx(&"sfx_explode")
