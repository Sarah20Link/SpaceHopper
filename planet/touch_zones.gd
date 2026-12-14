class_name TouchZones
extends Control
## Scheme B gestures. Left 40%: hold left/right half to walk (writes
## InputRouter.touch_move). Right: tap = attack, swipe up = jump (held while
## the finger stays down), swipe down = drop through.

signal swipe_down

@export var left_fraction := 0.4
@export var swipe_dist := 16.0
@export var tap_dist := 10.0
@export var tap_ms := 250

var ignore: Array[Control] = []  ## controls whose rect must not start a gesture

var _move_idx := -1
var _act_idx := -1
var _act_start := Vector2.ZERO
var _act_ms := 0
var _jumping := false
var _dropped := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _exit_tree() -> void:
	InputRouter.touch_move = Vector2.ZERO
	if _jumping:
		InputRouter.set_action(&"jump", false)


## Local x where the walk zone starts: left side, or right side when left-handed.
func _zone_x0() -> float:
	return size.x * (1.0 - left_fraction) if InputRouter.left_handed else 0.0


func _in_move_zone(p: Vector2) -> bool:
	var lx := p.x - global_position.x - _zone_x0()
	return lx >= 0.0 and lx < size.x * left_fraction


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			for c in ignore:
				if c.get_global_rect().has_point(p):
					return
			if _in_move_zone(p):
				if _move_idx == -1:
					_move_idx = event.index
					_set_move(p)
			elif _act_idx == -1:
				_act_idx = event.index
				_act_start = p
				_act_ms = Time.get_ticks_msec()
				_jumping = false
				_dropped = false
		elif event.index == _move_idx:
			_move_idx = -1
			InputRouter.touch_move = Vector2.ZERO
			queue_redraw()
		elif event.index == _act_idx:
			_end_act(p)
	elif event is InputEventScreenDrag:
		if event.index == _move_idx:
			_set_move(event.position)
		elif event.index == _act_idx and not _jumping and not _dropped:
			var d: Vector2 = event.position - _act_start
			if d.y < -swipe_dist:
				_jumping = true
				InputRouter.set_action(&"jump", true)
			elif d.y > swipe_dist:
				_dropped = true
				swipe_down.emit()


func _set_move(p: Vector2) -> void:
	var lx := p.x - global_position.x - _zone_x0()
	InputRouter.touch_move = Vector2(-1.0 if lx < size.x * left_fraction * 0.5 else 1.0, 0.0)
	queue_redraw()


func _end_act(p: Vector2) -> void:
	_act_idx = -1
	if _jumping:
		_jumping = false
		InputRouter.set_action(&"jump", false)
	elif not _dropped and (p - _act_start).length() < tap_dist and Time.get_ticks_msec() - _act_ms < tap_ms:
		InputRouter.set_action(&"attack", true)
		get_tree().create_timer(0.08).timeout.connect(func() -> void: InputRouter.set_action(&"attack", false))


func _draw() -> void:
	var w := size.x * left_fraction
	draw_set_transform(Vector2(_zone_x0(), 0))  # walk zone moves; its < > order stays
	var on := _move_idx != -1
	var c := Color(1, 1, 1, 0.12)
	draw_rect(Rect2(0, 52, w * 0.5, size.y - 52), c, false)
	draw_rect(Rect2(w * 0.5, 52, w * 0.5, size.y - 52), c, false)
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(w * 0.25 - 4, size.y - 20), "<", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.5 if on else 0.25))
	draw_string(f, Vector2(w * 0.75 - 4, size.y - 20), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.5 if on else 0.25))
	draw_set_transform(Vector2.ZERO)
	var hint_x := size.x * (0.05 if InputRouter.left_handed else 0.62)
	draw_string(f, Vector2(hint_x, size.y - 20), "tap: shoot  swipe up: jump", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.3))
