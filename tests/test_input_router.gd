extends RefCounted

var runner


func test_drag_delta_is_consumed() -> void:
	var r: Node = load("res://input/input_router.gd").new()
	r.add_drag(Vector2(3, 4))
	r.add_drag(Vector2(1, 0))
	runner.check(r.take_drag_delta() == Vector2(4, 4), "drag accumulates")
	runner.check(r.take_drag_delta() == Vector2.ZERO, "drag resets after take")
	r.free()


func test_touch_move_is_clamped() -> void:
	var r: Node = load("res://input/input_router.gd").new()
	r.touch_move = Vector2(3, 0)
	runner.check(is_equal_approx(r.move().length(), 1.0), "touch move limited to 1")
	r.free()
