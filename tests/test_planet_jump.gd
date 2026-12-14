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


func test_no_double_jump() -> void:
	var a := JumpAssist.new()
	a.tick(0.016, true, false)
	runner.check(a.tick(0.016, false, true), "first jump")
	runner.check(not a.tick(0.016, false, true), "no second jump in air")
