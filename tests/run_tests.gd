extends SceneTree
## Minimal headless test runner: godot --headless -s tests/run_tests.gd
## Runs every test_*.gd in tests/; each test_* method returns nothing and
## calls check(cond, msg). Exit code 1 on any failure.

var failures := 0
var passed := 0


func _init() -> void:
	await process_frame  # autoloads (GameState...) must exist before scripts that use them compile
	var dir := DirAccess.open("res://tests")
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			var suite: Object = load("res://tests/" + f).new()
			suite.set("runner", self)
			for m in suite.get_method_list():
				if String(m.name).begins_with("test_"):
					suite.call(m.name)
	print("tests: %d passed, %d failed" % [passed, failures])
	quit(1 if failures > 0 else 0)


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures += 1
		printerr("FAIL: " + msg)
