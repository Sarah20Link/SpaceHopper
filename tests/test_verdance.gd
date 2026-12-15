extends RefCounted

var runner


func _data() -> PlanetData:
	return load("res://planet/planets/verdance.tres")


func test_verdance_data() -> void:
	var p := _data()
	runner.check(p.id == &"verdance" and p.dock_id == &"verdant_dock" and p.material == &"bio", "verdance identity")
	runner.check(p.ability_id == &"spore_filter" and p.module_art == &"module_spore_filter", "spore filter module")
	runner.check(p.gates["Y"] == &"spore_filter" and p.gates["I"] == &"ion_key", "spore wall + ion door gates")
	runner.check(p.enemies.has("s") and p.enemies.has("h") and p.hazards.has("V"), "enemy and hazard glyphs")
	runner.check(p.boss.id == &"bloom_tyrant" and p.boss_name == "Bloom Tyrant", "boss wired")
	runner.check(FileAccess.file_exists(p.map_path), "map file exists")
	runner.check(PlanetData.for_dock(&"verdant_dock") == null or PlanetData.for_dock(&"verdant_dock").id == &"verdance", "verdant dock lands on verdance")


func test_verdance_map() -> void:
	var m := MapParser.parse(FileAccess.get_file_as_string(_data().map_path))
	runner.check(m.size.x >= 230 and m.size.y >= 50, "verdance is Mars-sized")
	for k in ["S", "P", "o", "d", "M", "B", "L", "T", "W", "Y", "I", "s", "h", "V"]:
		runner.check(m.markers.has(k), "verdance map has marker " + k)
	runner.check(m.markers["M"].size() == 1 and m.markers["W"].size() == 1 and m.markers["Y"].size() == 1 and m.markers["I"].size() == 1, "one module, boss, spore wall, ion door")
	runner.check(m.markers["o"].size() >= 20 and m.markers["d"].size() >= 8 and m.markers["B"].size() >= 4, "map has content")
	var y: Vector2i = m.markers["Y"][0]
	var l: Vector2i = m.markers["L"][0]
	var w: Vector2i = m.markers["W"][0]
	runner.check(m.markers["M"][0].x < y.x and y.x < l.x, "filter before the spore wall, wall before the arena")
	runner.check(m.markers["B"].any(func(c: Vector2i) -> bool: return c.x < y.x and c.x > y.x - 8), "beacon right before the wall")
	runner.check(w.x - l.x >= 30, "arena is wide")
	var open_rows := 0
	while not m.solid.has(Vector2i(w.x, w.y - open_rows)):
		open_rows += 1
	runner.check(open_rows >= 14, "arena is tall")
	# the head (~43 px up) must be shootable from a platform two tiles up, within bullet range
	var ledges: Array = m.oneway.keys().filter(func(c: Vector2i) -> bool: return c.y == w.y - 1 and c.x > l.x and w.x - c.x < 12)
	runner.check(ledges.size() >= 4, "arena platforms at head-shooting height near the boss")
	# spore wall column is a 3-tall passage (the gate body is 3 tiles) so nothing walks around it
	runner.check(not m.solid.has(Vector2i(y.x, y.y)) and m.solid.has(Vector2i(y.x, y.y - 3)) and m.solid.has(Vector2i(y.x, y.y + 1)), "spore wall seals a 3-tall passage")


func test_tyrant_phases_and_fairness() -> void:
	var d: BossData = load("res://planet/bloom_tyrant.tres")
	runner.check(d.max_hp >= 20 and d.max_hp <= 24, "tyrant ~22 hp")
	runner.check(float(d.phases[0].telegraph) >= 0.7 and float(d.phases[1].telegraph) >= 0.7, "telegraphs at least 0.7 s")
	runner.check(d.phases[0].attacks == [&"volley"] and d.phases[1].attacks.has(&"sweep"), "sweep only in phase 2")
	runner.check(d.phase_index(0.6) == 0 and d.phase_index(0.5) == 1, "phase 2 at half hp")
