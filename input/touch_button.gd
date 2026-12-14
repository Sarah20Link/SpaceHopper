class_name TouchButton
extends Control
## Round on-screen button that presses an input action while a finger is on it.
## Multi-touch safe. Hit area is the control's rect (keep it >= 40x40 viewport px).

@export var action: StringName = &"jump"
@export var label := ""

var _index := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _index == -1 and get_global_rect().has_point(event.position):
			_index = event.index
			InputRouter.set_action(action, true)
			queue_redraw()
		elif not event.pressed and event.index == _index:
			_release()


func _exit_tree() -> void:
	if _index != -1:
		_release()


func _release() -> void:
	_index = -1
	InputRouter.set_action(action, false)
	queue_redraw()


func _draw() -> void:
	var c := size / 2
	var r := minf(size.x, size.y) / 2 - 1
	draw_circle(c, r, Color(1, 1, 1, 0.35 if _index != -1 else 0.15))
	draw_arc(c, r, 0, TAU, 32, Color(1, 1, 1, 0.5), 1.0)
	if label != "":
		draw_string(ThemeDB.fallback_font, c + Vector2(-r, 4), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2, 10)
