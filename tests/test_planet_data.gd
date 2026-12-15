extends RefCounted

var runner


func test_claim_and_chart() -> void:
	var g: Node = load("res://autoload/game_state.gd").new()
	runner.check(g.is_charted(&"mars_dock") and g.is_charted(&"phobos_dock"), "mars + phobos always charted")
	runner.check(not g.is_charted(&"ice_dock") and not g.is_charted(&"verdant_dock") and not g.is_charted(&"nowhere"), "rest locked")
	g.claim_planet(&"mars")
	g.claim_planet(&"mars")
	g.claim_planet(&"bogus")
	runner.check(g.claimed == [&"mars"], "claim is idempotent, unknown ignored")
	runner.check(g.is_charted(&"ice_dock") and not g.is_charted(&"verdant_dock"), "mars claim charts kryo only")
	g.claim_planet(&"kryo")
	runner.check(g.is_charted(&"verdant_dock"), "kryo claim charts verdance")
	g.new_game()
	runner.check(g.claimed.is_empty(), "new game clears claims")
	g.free()


func test_claim_save_roundtrip() -> void:
	var g: Node = load("res://autoload/game_state.gd").new()
	g.claim_planet(&"mars")
	var d: Dictionary = JSON.parse_string(JSON.stringify(g.to_dict()))
	var h: Node = load("res://autoload/game_state.gd").new()
	runner.check(h.from_dict(d) and h.claimed == [&"mars"], "claims survive save")
	d.claimed = ["kryo", "kryo", "bogus", 7, "mars"]
	runner.check(h.from_dict(d) and h.claimed == [&"kryo", &"mars"], "bad claims dropped, deduped")
	d.claimed = "mars"
	runner.check(not h.from_dict(d), "wrong claimed type refused")
	d.erase("claimed")
	runner.check(h.from_dict(d) and h.claimed.is_empty(), "old save without claims loads")
	g.free()
	h.free()


func test_planet_data_mars() -> void:
	var p := PlanetData.for_dock(&"mars_dock")
	runner.check(p != null and p.id == &"mars" and p.boss.id == &"rust_warden", "mars dock -> mars data")
	runner.check(PlanetData.for_dock(&"phobos_dock") == null, "no planet at phobos")
	runner.check(p.gates["G"] == &"thermal_plating" and p.gates["I"] == &"ion_key", "gate glyphs map to abilities")
	runner.check(p.enemies.has("C") and p.hazards.has("V"), "mars enemy and hazard glyphs")


func test_ion_door() -> void:
	var p := PlanetData.for_dock(&"mars_dock")
	var m := MapParser.parse(FileAccess.get_file_as_string(p.map_path))
	runner.check(m.markers["I"].size() == 1, "one Ion door on mars")
	var door: Vector2i = m.markers["I"][0]
	runner.check(m.markers["G"][0].x != door.x and (m.markers["d"] as Array).any(func(c: Vector2i) -> bool: return c.x < door.x and c.y == door.y), "data core sits behind the door")
	# walking from the pilot start to the boss never needs the door: every marker on the route is on the top corridor
	runner.check(door.y > m.markers["P"][0].y + 10, "door is off the main corridor")
