extends RefCounted

var runner


func _gs() -> Node:
	return load("res://autoload/game_state.gd").new()


func test_hauler_tradeoff_and_art() -> void:
	var g := _gs()
	var scout: Dictionary = g.ship_stats()
	runner.check(g.ship_art(true) == &"ship_parked" and g.ship_art(false) == &"ship_player", "scout art")
	g.add_rp(40)
	g.add_material(&"iron", 10)
	runner.check(not g.buy_part(&"hull_hauler"), "hauler needs ice")
	g.add_material(&"ice", 6)
	runner.check(g.buy_part(&"hull_hauler") and g.equip(&"hull_hauler"), "buy+equip hauler")
	var s: Dictionary = g.ship_stats()
	runner.check(s.hull_max > scout.hull_max and s.speed_mult < scout.speed_mult, "more hull, slower")
	runner.check(g.ship_art(true) == &"ship_hauler_parked" and g.ship_art(false) == &"ship_hauler", "hauler art")
	g.free()


func test_beam_and_part_count() -> void:
	var g := _gs()
	var b: PartData = g.get_part(&"weapon_beam")
	runner.check(b != null and b.pattern == &"pierce" and b.cost.has("bio"), "beam pierces, costs bio")
	runner.check(g.all_parts().size() == 11, "11 parts incl. paints")
	g.free()


func test_all_claimed() -> void:
	var g := _gs()
	for p in [&"mars", &"kryo"]:
		g.claim_planet(p)
	runner.check(not g.all_claimed(), "two of three")
	g.claim_planet(&"verdance")
	runner.check(g.all_claimed(), "all three")
	g.free()
