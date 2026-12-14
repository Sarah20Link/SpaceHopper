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
