extends RefCounted

var runner


func test_payout_arrival_vs_towed() -> void:
	runner.check(Flight.payout(7, 10, true) == 17, "arrival adds bonus")
	runner.check(Flight.payout(7, 10, false) == 7, "towed keeps collected, no bonus")


func test_shield_written_back() -> void:
	var f := Flight.new()
	var gs: Node = load("res://autoload/game_state.gd").new()
	gs.shield = 50.0
	f.gs = gs
	f.hull = 100.0
	f.take_damage(20.0)
	runner.check(gs.shield == 30.0 and f.hull == 100.0, "shield takes hit and is written to GameState")
	f.take_damage(40.0)
	runner.check(gs.shield == 0.0 and f.hull == 90.0, "overflow hits hull")
	gs.free()
	f.free()


func test_dock_validation() -> void:
	runner.check(RouteData.safe_dock(&"nowhere") == &"mars_dock", "unknown location falls back")
	runner.check(RouteData.dest_for(&"mars_dock", &"phobos_dock") == &"phobos_dock", "valid dest kept")
	runner.check(RouteData.dest_for(&"mars_dock", &"bogus") == &"phobos_dock", "bad dest -> other dock")
	runner.check(RouteData.dest_for(&"bogus", null) == &"phobos_dock", "bad from and null dest")
	runner.check(RouteData.dest_for(&"mars_dock", &"mars_dock") == &"phobos_dock", "same dock -> other")


func test_clamp_ship_tall_screen() -> void:
	var hit := Vector2(30, 14)
	runner.check(Flight.clamp_ship(Vector2(-5, 999), hit, Vector2(480, 360)) == Vector2(15, 353), "ship clamps to the taller screen")
	runner.check(Flight.clamp_ship(Vector2(100, 300), hit, Vector2(480, 360)) == Vector2(100, 300), "y beyond 270 is legal on 4:3")


func test_settings_flags_validated() -> void:
	var gs: Node = load("res://autoload/game_state.gd").new()
	gs.new_game()
	runner.check(gs.settings.left_handed == false and gs.settings.show_fps == false, "new flags default off")
	var d: Dictionary = gs.to_dict()
	d.settings = {"left_handed": "yes", "show_fps": true}
	gs.from_dict(d)
	runner.check(gs.settings.left_handed == false and gs.settings.show_fps == true, "non-bool flag loads as off, bool kept")
	gs.free()


func test_galaxy_destinations() -> void:
	runner.check(RouteData.DESTS.size() == 4, "four map destinations")
	var gs: Node = load("res://autoload/game_state.gd").new()
	runner.check(not gs.is_charted(&"ice_dock") and not gs.is_charted(&"verdant_dock"), "ice and verdant locked")
	runner.check(RouteData.dest_for(&"mars_dock", &"ice_dock") == &"phobos_dock", "locked dest -> other dock")
	runner.check(RouteData.dest_for(&"phobos_dock", &"verdant_dock") == &"mars_dock", "locked dest from Phobos -> Mars")
	for id: StringName in RouteData.DOCK_NAMES:
		runner.check(gs.is_charted(id), "real dock %s is unlocked" % id)
	gs.free()
