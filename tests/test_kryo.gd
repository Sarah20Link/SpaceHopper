extends RefCounted

var runner


func _data() -> PlanetData:
	return load("res://planet/planets/kryo.tres")


func test_kryo_map() -> void:
	var p := _data()
	runner.check(p.id == &"kryo" and p.dock_id == &"ice_dock" and p.material == &"ice", "kryo data")
	var m := MapParser.parse(FileAccess.get_file_as_string(p.map_path))
	runner.check(m.size.x >= 230 and m.size.y >= 50, "kryo map is Mars-sized")
	for k in ["S", "P", "o", "d", "M", "B", "I", "L", "T", "W", "E", "D", "N", "F", "f"]:
		runner.check(m.markers.has(k), "kryo map has marker " + k)
	for k: String in m.markers:
		runner.check(k in ["S", "P", "o", "d", "M", "B", "I", "L", "T", "W", "E", "D", "N", "F", "f"] , "no unknown glyph " + k)
	runner.check(m.markers["M"].size() == 1 and m.markers["W"].size() == 1, "one Ion Key, one boss")
	runner.check(m.markers["I"].size() == 2 and m.markers["d"].size() >= 6 and m.markers["B"].size() >= 3, "two doors, cores, beacons")
	var key: Vector2i = m.markers["M"][0]
	var boss_door: Vector2i = (m.markers["I"] as Array).filter(func(c: Vector2i) -> bool: return c.y < 30)[0]
	var vault_door: Vector2i = (m.markers["I"] as Array).filter(func(c: Vector2i) -> bool: return c.y >= 30)[0]
	runner.check(key.x < boss_door.x and key.x < vault_door.x, "key is found before both doors")
	runner.check(boss_door.x < (m.markers["L"][0] as Vector2i).x and (m.markers["L"][0] as Vector2i).x < (m.markers["W"][0] as Vector2i).x, "door, then arena lock, then boss")
	runner.check((m.markers["W"][0] as Vector2i).x - (m.markers["L"][0] as Vector2i).x >= 20, "arena is wide")


func test_ion_gate() -> void:
	var p := _data()
	runner.check(p.ability_id == &"ion_key" and p.gates["I"] == &"ion_key" and p.module_art == &"module_ion_key", "ion key opens I")
	runner.check(PlanetData.for_dock(&"ice_dock") != null and PlanetData.for_dock(&"ice_dock").id == &"kryo", "ice dock -> kryo")


func test_thin_ice_timing() -> void:
	var ice := ThinIce.new()
	ice.tick(0.5, false)
	runner.check(ice.state == ThinIce.State.INTACT, "nobody on it: intact")
	ice.tick(0.1, true)
	runner.check(ice.state == ThinIce.State.CRACKING, "stand on it: cracks")
	ice.tick(0.4, false)
	runner.check(ice.state == ThinIce.State.CRACKING, "still cracking before 0.6 s, even after stepping off")
	ice.tick(0.25, false)
	runner.check(ice.state == ThinIce.State.BROKEN, "broken ~0.6 s after the first step")
	ice.tick(2.5, false)
	runner.check(ice.state == ThinIce.State.BROKEN, "stays broken for a few seconds")
	ice.tick(1.0, false)
	runner.check(ice.state == ThinIce.State.INTACT, "respawns")
	ice.free()


func test_maw_data() -> void:
	var d: BossData = load("res://planet/glacier_maw.tres")
	runner.check(d.id == &"glacier_maw" and d.max_hp <= 18, "maw is gentle")
	runner.check(d.phase_index(0.9) == 0 and d.phase_index(0.4) == 1, "phase 2 below 50%")
	runner.check(d.phases[1].attacks.has(&"spikes") and not d.phases[0].attacks.has(&"spikes"), "spikes only in phase 2")
	runner.check(float(d.phases[0].telegraph) >= 0.7 and float(d.phases[1].telegraph) >= 0.7, "telegraphs >= 0.7 s")
	runner.check(_data().boss == d or _data().boss.id == &"glacier_maw", "kryo uses the maw")


func _step(maw: GlacierMaw, until: Callable, limit := 10.0) -> float:
	var t := 0.0
	while not until.call() and t < limit:
		maw._physics_process(0.05)
		t += 0.05
	return t


func test_maw_cycle() -> void:
	var root: Node = (Engine.get_main_loop() as SceneTree).root
	var pilot := Node2D.new()
	pilot.position = Vector2(100, 0)
	root.add_child(pilot)
	var maw := GlacierMaw.new()
	maw.data = load("res://planet/glacier_maw.tres")
	maw.target = pilot
	maw.position = Vector2(0, 0)
	root.add_child(maw)
	runner.check(maw.is_dormant(), "maw sleeps until started")
	maw.start()
	_step(maw, func() -> bool: return maw._state == Boss.State.TELEGRAPH)
	runner.check(is_equal_approx(maw.global_position.x, 100.0), "rumble marks the pilot's spot")
	maw.hit()
	runner.check(maw.hp == maw.data.max_hp, "no damage while hidden")
	var tele := _step(maw, func() -> bool: return maw._state != Boss.State.TELEGRAPH)
	runner.check(tele >= 0.95, "bite telegraph is a full second")
	runner.check(maw._state == GlacierMaw.BITE, "then it bites")
	maw.hit()
	runner.check(maw.hp == maw.data.max_hp, "no damage during the bite")
	_step(maw, func() -> bool: return maw._state == Boss.State.STUN)
	maw.hit()
	runner.check(maw.hp == maw.data.max_hp - 1, "damage while exposed")
	maw.hp = 9
	maw.hit()
	runner.check(maw._phase == 1, "phase 2 at half hp")
	_step(maw, func() -> bool: return maw._state == Boss.State.REST)
	var spikes := false
	for i in 4:  # phase 2 alternates bite / spikes
		_step(maw, func() -> bool: return maw._state == Boss.State.TELEGRAPH)
		spikes = spikes or maw._attack == &"spikes"
		if maw._attack == &"spikes":
			var n := 0
			for c in maw.get_children():
				if c is IceSpike:
					n += 1
					runner.check((c as IceSpike).warn >= 0.7, "spike shadow lasts >= 0.7 s")
			runner.check(n >= 3, "spike rain has several spikes")
		_step(maw, func() -> bool: return maw._state == Boss.State.REST and maw._t > 1.0)
	runner.check(spikes, "phase 2 rains spikes")
	maw.reset()
	runner.check(maw.is_dormant() and maw.hp == maw.data.max_hp, "reset after the pilot dies")
	maw.free()
	pilot.free()
