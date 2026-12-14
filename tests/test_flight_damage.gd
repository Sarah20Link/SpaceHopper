extends RefCounted

var runner


func test_shield_absorbs_before_hull() -> void:
	var r := FlightDamage.apply(50.0, 100.0, 20.0)
	runner.check(r == Vector2(30, 100), "shield takes damage first")


func test_overflow_hits_hull_and_clamps() -> void:
	var r := FlightDamage.apply(5.0, 100.0, 20.0)
	runner.check(r == Vector2(0, 85), "overflow goes to hull")
	runner.check(FlightDamage.apply(0.0, 10.0, 50.0).y == 0.0, "hull clamps at 0")
