extends RefCounted

var runner


func _gs() -> Node:
	return load("res://autoload/game_state.gd").new()


func test_spend_and_afford() -> void:
	var g := _gs()
	g.add_rp(10)
	g.add_material(&"iron", 5)
	runner.check(g.can_afford({"rp": 10, "iron": 5}), "exact funds affordable")
	runner.check(not g.can_afford({"rp": 11}), "short rp not affordable")
	runner.check(not g.spend({"rp": 5, "iron": 6}), "spend refuses when short")
	runner.check(g.rp == 10 and g.materials[&"iron"] == 5, "failed spend changes nothing")
	runner.check(g.spend({"rp": 4, "iron": 5}), "spend ok")
	runner.check(g.rp == 6 and g.materials[&"iron"] == 0, "spend deducts")
	g.free()


func test_buy_and_equip() -> void:
	var g := _gs()
	runner.check(g.part(PartData.Slot.WEAPON).id == &"weapon_pulse", "starter weapon equipped")
	runner.check(not g.equip(&"weapon_scatter"), "equip refuses unowned part")
	runner.check(not g.buy_part(&"weapon_scatter"), "buy refuses when broke")
	g.add_rp(20)
	g.add_material(&"iron", 6)
	runner.check(g.buy_part(&"weapon_scatter"), "buy when affordable")
	runner.check(not g.buy_part(&"weapon_scatter"), "no double buy")
	runner.check(g.equip(&"weapon_scatter"), "equip owned")
	runner.check(g.ship_stats().pattern == &"spread", "stats follow loadout")
	runner.check(g.equip(&"weapon_pulse"), "swap back is free")
	g.free()


func test_shield_repair_cost() -> void:
	var g := _gs()
	var iron: Dictionary = g.shield_repair_cost(10, false)
	var rp: Dictionary = g.shield_repair_cost(10, true)
	runner.check(iron.has("iron") and rp.has("rp"), "cost keyed by currency")
	runner.check(rp.rp > iron.iron, "rp repair is the expensive option")
	g.add_material(&"iron", 10)
	g.add_material(&"iron", 0)
	g.add_rp(0)
	g.owned_parts.append(&"shield_heavy")
	g.equip(&"shield_heavy")
	runner.check(g.shield_repair_cost(10, false).iron > iron.iron, "heavy shield costs more to repair")
	g.free()


func test_shield_repair_and_clamp() -> void:
	var g := _gs()
	var smax: float = g.ship_stats().shield_max
	g.shield = 0.0
	runner.check(not g.repair_shield(10, false), "repair refused without iron")
	g.add_material(&"iron", 100)
	runner.check(g.repair_shield(10, false) and g.shield == 10.0, "repair adds points")
	g.repair_shield(9999, false)
	runner.check(g.shield == smax, "repair clamps to shield_max")
	runner.check(not g.repair_shield(5, false), "full shield: nothing to repair")
	g.shield = smax
	g.owned_parts.append(&"shield_heavy")
	g.equip(&"shield_heavy")
	g.equip(&"shield_std")
	runner.check(g.shield <= g.ship_stats().shield_max, "equip clamps shield")
	g.free()


func test_dict_round_trip() -> void:
	var g := _gs()
	g.add_rp(7)
	g.add_material(&"iron", 3)
	g.set_flag(&"boss_rust_warden_defeated")
	g.grant_ability(&"thermal_plating")
	g.owned_parts.append(&"paint_teal")
	g.equip(&"paint_teal")
	g.location = &"phobos_dock"
	g.shield = 12.0
	var d: Dictionary = JSON.parse_string(JSON.stringify(g.to_dict()))  # via real JSON
	var h := _gs()
	h.from_dict(d)
	runner.check(h.rp == 7 and h.materials[&"iron"] == 3, "currencies survive")
	runner.check(h.get_flag(&"boss_rust_warden_defeated") == true, "flag survives")
	runner.check(h.has_ability(&"thermal_plating"), "ability survives")
	runner.check(h.part(PartData.Slot.PAINT).id == &"paint_teal", "loadout survives")
	runner.check(h.location == &"phobos_dock" and h.shield == 12.0, "location and shield survive")
	runner.check(h.get_flag(&"nope") == false, "unset flag is false")
	g.free()
	h.free()


func test_from_dict_validates() -> void:
	var g: Node = load("res://autoload/game_state.gd").new()
	var d: Dictionary = g.to_dict()
	d.location = "venus_dock"
	d.rp = -5
	d.loadout = {"weapon": "weapon_scatter", "engine": "nonsense"}  # scatter not owned
	runner.check(g.from_dict(d), "valid shape accepted")
	runner.check(g.location == &"mars_dock", "bad location falls back")
	runner.check(g.rp == 0, "negative rp clamps")
	runner.check(g.loadout.weapon == &"weapon_pulse" and g.loadout.engine == &"engine_std", "bad loadout falls back to starter")
	g.rp = 9
	runner.check(not g.from_dict({"rp": "lots"}) and g.rp == 9, "wrong type refused, state untouched")
	g.free()
