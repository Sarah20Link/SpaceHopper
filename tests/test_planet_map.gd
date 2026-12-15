extends RefCounted

var runner

const SAMPLE := "####\n#P.#\n#.C=\n####\n"


func test_parse_markers_and_cells() -> void:
	var m := MapParser.parse(SAMPLE)
	runner.check(m.size == Vector2i(4, 4), "map size")
	runner.check(m.markers["P"] == [Vector2i(1, 1)], "P marker cell")
	runner.check(m.markers["C"] == [Vector2i(2, 2)], "C marker cell")
	runner.check(m.oneway.has(Vector2i(3, 2)) and not m.solid.has(Vector2i(3, 2)), "one-way cell")
	runner.check(not m.solid.has(Vector2i(1, 1)), "marker is air")
	runner.check(MapParser.foot(Vector2i(1, 1)) == Vector2(24, 32), "foot = bottom centre of cell")


func test_tile_choice() -> void:
	var m := MapParser.parse(".....\n..##.\n.####\n.####\n")
	runner.check(MapParser.tile_for(m, Vector2i(2, 1)) == "outer_corner_tl", "top-left corner")
	runner.check(MapParser.tile_for(m, Vector2i(3, 1)) == "outer_corner_tr", "top-right corner")
	runner.check(MapParser.tile_for(m, Vector2i(1, 3)) == "edge_left", "left edge")
	runner.check(MapParser.tile_for(m, Vector2i(2, 2)) == "inner_corner_tl", "inner corner under notch")
	runner.check(MapParser.tile_for(m, Vector2i(3, 3)).begins_with("fill_"), "fill")
	runner.check(MapParser.is_cave(MapParser.parse("#\n.\n"), Vector2i(0, 1)), "air under rock is cave")


func test_real_map_has_route_markers() -> void:
	var m := MapParser.parse(FileAccess.get_file_as_string("res://planet/maps/mars_outskirts.txt"))
	for k in ["S", "P", "C", "V", "o", "d", "M", "B", "G", "L", "T", "W"]:
		runner.check(m.markers.has(k), "mars map has marker " + k)
	runner.check(m.markers["M"].size() == 1 and m.markers["W"].size() == 1, "one module, one boss")
	runner.check(m.size.x >= 230 and m.size.y >= 50, "map is the doubled size")
	runner.check(m.markers["d"].size() >= 6 and m.markers["C"].size() >= 12, "map has content")
	var w: Vector2i = m.markers["W"][0]
	var l: Vector2i = m.markers["L"][0]
	runner.check(w.x - l.x >= 30, "arena is wide")
	var open_rows := 0
	while not m.solid.has(Vector2i(w.x, w.y - open_rows)):
		open_rows += 1
	runner.check(open_rows >= 14, "arena is tall")
	runner.check(m.markers["G"][0].x < l.x and m.markers["M"][0].x < m.markers["G"][0].x, "plating before gate")


func test_boss_phase_selection() -> void:
	var d: BossData = load("res://planet/rust_warden.tres")
	runner.check(d.phase_index(1.0) == 0 and d.phase_index(0.6) == 0, "phase 1 above 50%")
	runner.check(d.phase_index(0.4) == 1 and d.phase_index(0.01) == 1, "phase 2 below 50%")
	runner.check(d.phases[1].attacks.has(&"slam") and not d.phases[0].attacks.has(&"slam"), "slam only in phase 2")
	runner.check(float(d.phases[1].telegraph) < float(d.phases[0].telegraph), "phase 2 telegraph shorter")
	runner.check(d.max_hp <= 16 and float(d.phases[0].telegraph) >= 0.9 and float(d.phases[1].telegraph) >= 0.65, "warden is gentle")


func test_boss_relock_guard() -> void:
	runner.check(BossData.can_lock(false, false, true), "fresh boss locks arena")
	runner.check(not BossData.can_lock(true, false, true), "already locked")
	runner.check(not BossData.can_lock(false, false, false), "no relock while dying")
	runner.check(not BossData.can_lock(false, true, true), "no relock after defeat")
