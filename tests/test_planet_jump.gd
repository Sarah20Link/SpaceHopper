extends RefCounted

var runner


func test_jump_on_floor() -> void:
	var a := JumpAssist.new()
	runner.check(a.tick(0.016, true, true), "jump fires on floor")
	runner.check(not a.tick(0.016, true, false), "no jump without press")


func test_coyote_window() -> void:
	var a := JumpAssist.new()
	a.tick(0.016, true, false)
	runner.check(a.tick(0.05, false, true), "jump within coyote time")
	var b := JumpAssist.new()
	b.air_jumps = 0
	b.tick(0.016, true, false)
	b.tick(0.12, false, false)
	runner.check(not b.tick(0.016, false, true), "no jump after coyote expired")


func test_jump_buffer() -> void:
	var a := JumpAssist.new()
	a.tick(0.016, false, true)
	runner.check(a.tick(0.05, true, false), "buffered press fires on landing")
	var b := JumpAssist.new()
	b.tick(0.016, false, true)
	b.tick(0.2, false, false)
	runner.check(not b.tick(0.016, true, false), "stale buffer ignored")


func test_air_jump_caps_and_resets() -> void:
	var a := JumpAssist.new()
	a.tick(0.016, true, false)
	runner.check(a.tick(0.016, false, true) and not a.air_jumped, "ground jump is not an air jump")
	runner.check(a.tick(0.016, false, true) and a.air_jumped, "one air jump")
	runner.check(not a.tick(0.016, false, true), "capped at air_jumps")
	a.tick(0.3, false, false)
	a.tick(0.016, true, false)
	a.tick(0.016, false, true)
	runner.check(a.tick(0.016, false, true), "air jump resets on floor")


func test_coyote_then_air_jump() -> void:
	var a := JumpAssist.new()
	a.tick(0.016, true, false)
	runner.check(a.tick(0.05, false, true) and not a.air_jumped, "coyote jump counts as ground jump")
	runner.check(a.tick(0.016, false, true) and a.air_jumped, "then air jump")
	runner.check(not a.tick(0.016, false, true), "then nothing")


func test_air_jump_not_spent_on_landing() -> void:
	var a := JumpAssist.new()
	a.air_jumps = 0
	a.tick(0.016, false, true)
	runner.check(a.tick(0.02, true, false) and not a.air_jumped, "buffered landing jump is a ground jump")
	runner.check(not a.tick(0.016, false, true), "air_jumps 0 disables double jump")
