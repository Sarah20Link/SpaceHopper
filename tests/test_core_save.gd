extends RefCounted

var runner
const DIR := "user://test_save/"


func _svc(name: String) -> Node:
	DirAccess.make_dir_recursive_absolute(DIR)
	var s: Node = load("res://autoload/save_service.gd").new()
	s.path = DIR + name + ".json"
	s.state = load("res://autoload/game_state.gd").new()
	s.delete_save()
	return s


func _put(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _done(s: Node) -> void:
	s.delete_save()
	s.state.free()
	s.free()


func test_save_load_round_trip() -> void:
	var s := _svc("rt")
	runner.check(not s.has_save() and not s.load_game(), "no save: load fails")
	s.state.add_rp(42)
	runner.check(s.save_game() and s.has_save(), "save ok")
	s.state.add_rp(1)
	runner.check(s.save_game(), "second save ok (rotates .bak)")
	s.state.new_game()
	runner.check(s.load_game() and s.state.rp == 43, "load restores state")
	_done(s)


func test_corrupt_main_falls_back_to_bak() -> void:
	var s := _svc("bak")
	s.state.add_rp(5)
	s.save_game()
	s.state.add_rp(5)
	s.save_game()  # main rp=10, bak rp=5
	_put(s.path, "{not json")
	runner.check(s.load_game() and s.state.rp == 5, "corrupt main -> bak")
	_done(s)


func test_garbage_everywhere_fails_cleanly() -> void:
	var s := _svc("bad")
	_put(s.path, "garbage!!")
	_put(s.path + ".bak", "[1,2,3]")
	s.state.add_rp(9)
	runner.check(not s.load_game(), "garbage in both: load false")
	runner.check(s.state.rp == 9, "state untouched on failed load")
	_done(s)


func test_newer_version_refused() -> void:
	var s := _svc("newer")
	s.state.add_rp(7)
	s.save_game()
	var txt := FileAccess.get_file_as_string(s.path).replace('"version":1', '"version":99')
	_put(s.path, txt)
	s.state.rp = 3
	runner.check(not s.load_game(), "newer version: load false")
	runner.check(s.state.rp == 3, "newer version: state untouched")
	runner.check(FileAccess.get_file_as_string(s.path) == txt, "newer version: file kept")
	_done(s)


func test_failed_write_keeps_old_save() -> void:
	var s := _svc("fail")
	s.state.add_rp(5)
	s.save_game()
	DirAccess.make_dir_recursive_absolute(s.path + ".tmp")  # tmp cannot be opened as a file
	s.state.add_rp(5)
	runner.check(not s.save_game(), "failed write returns false")
	DirAccess.remove_absolute(s.path + ".tmp")
	s.state.new_game()
	runner.check(s.load_game() and s.state.rp == 5, "old save intact")
	_done(s)


func test_empty_main_does_not_replace_good_bak() -> void:
	var s := _svc("empty_main")
	s.state.add_rp(7)
	s.save_game()
	s.save_game()  # .bak now holds rp 7
	_put(s.path, "")  # main truncated, as after power loss
	s.state.add_rp(1)
	s.save_game()
	DirAccess.remove_absolute(s.path)
	s.state.new_game()
	runner.check(s.load_game() and s.state.rp == 7, "good .bak kept when main was empty")
	_done(s)
