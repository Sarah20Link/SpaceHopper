class_name VirtualStick
extends Control
## Floating touch stick: appears where a finger lands inside this control's
## rect and writes InputRouter.touch_move. Multi-touch safe (tracks one index).

@export var radius := 28.0          ## max knob travel, viewport px
@export var dead_zone := 0.15       ## fraction of radius
@export var horizontal_only := false
@export var ring: Texture2D         ## optional art drawn as the stick base

var _index := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _index == -1 and get_global_rect().has_point(event.position):
			_index = event.index
			_origin = event.position
			_knob = _origin
			_update()
		elif (not event.pressed or event.canceled) and event.index == _index:
			_release()
	elif event is InputEventScreenDrag and event.index == _index:
		_knob = event.position
		_update()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT] and _index != -1:
		_release()


func _release() -> void:
	_index = -1
	InputRouter.touch_move = Vector2.ZERO
	queue_redraw()


func _update() -> void:
	var off := (_knob - _origin).limit_length(radius)
	var v := off / radius
	if horizontal_only:
		v.y = 0.0
	if v.length() < dead_zone:
		v = Vector2.ZERO
	InputRouter.touch_move = v
	queue_redraw()


func _draw() -> void:
	if _index == -1:
		return
	var o := _origin - global_position
	if ring != null:
		draw_texture_rect(ring, Rect2(o - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(1, 1, 1, 0.5))
	else:
		draw_arc(o, radius, 0, TAU, 32, Color(1, 1, 1, 0.35), 1.0)
	draw_circle(o + (_knob - _origin).limit_length(radius), 8, Color(1, 1, 1, 0.45))
