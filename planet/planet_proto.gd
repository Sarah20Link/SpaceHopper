extends Node2D
## Greybox planet level + HUD + touch controls for the chosen InputRouter.planet_scheme.

const LEVEL := Rect2(0, 0, 1440, 540)
const WORLD := 1
const ONE_WAY := 2

@export var look_ahead := 40.0

var _pilot: Pilot
var _camera: Camera2D
var _hp_label: Label
var _fps_label: Label


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.1, 0.12, 0.16))
	_build_level()
	_build_actors()
	_build_ui()


func _process(delta: float) -> void:
	_camera.offset.x = lerpf(_camera.offset.x, _pilot.facing * look_ahead, minf(delta * 3.0, 1.0))
	_fps_label.text = "%d fps" % Engine.get_frames_per_second()


func _exit_tree() -> void:
	InputRouter.touch_move = Vector2.ZERO
	for a: StringName in [&"jump", &"attack", &"ability"]:
		InputRouter.set_action(a, false)


func _box(x: float, y: float, w: float, h: float, layer := WORLD, one_way := false) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = layer
	b.position = Vector2(x + w / 2.0, y + h / 2.0)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w, h)
	cs.shape = r
	cs.one_way_collision = one_way
	b.add_child(cs)
	var v := ColorRect.new()
	v.size = Vector2(w, h)
	v.position = -v.size / 2.0
	v.color = Color(0.55, 0.6, 0.7) if one_way else Color(0.38, 0.4, 0.46)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	add_child(b)


func _build_level() -> void:
	_box(-20, 0, 20, 540)              # level edges
	_box(1440, 0, 20, 540)
	_box(0, 500, 560, 40)              # floor, gap 560..620
	_box(620, 500, 820, 40)
	_box(120, 455, 80, 10)             # stepping ledges (45 px apart)
	_box(220, 415, 80, 10)
	_box(320, 375, 100, 10)
	_box(760, 450, 80, 10)
	_box(860, 180, 20, 260)            # shaft walls, open 60 px at the bottom
	_box(980, 180, 20, 260)
	for i in 7:                        # shaft steps, alternating sides
		_box(930.0 if i % 2 == 0 else 880.0, 460.0 - i * 40.0, 50, 8)
	_box(1000, 180, 440, 16)           # top ledge
	_box(1100, 455, 140, 6, ONE_WAY, true)
	var beacon := Area2D.new()
	beacon.collision_layer = 0
	beacon.collision_mask = 8
	beacon.position = Vector2(680, 488)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20, 24)
	cs.shape = r
	beacon.add_child(cs)
	var v := ColorRect.new()
	v.size = Vector2(4, 24)
	v.position = Vector2(-2, -12)
	v.color = Color(1, 0.85, 0.2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beacon.add_child(v)
	beacon.body_entered.connect(func(b: Node2D) -> void:
		if b is Pilot:
			(b as Pilot).checkpoint = Vector2(680, 499))
	add_child(beacon)


func _build_actors() -> void:
	_pilot = Pilot.new()
	_pilot.position = Vector2(40, 499)
	add_child(_pilot)
	_camera = Camera2D.new()
	_camera.position = Vector2(0, -14)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.0
	_camera.limit_left = int(LEVEL.position.x)
	_camera.limit_top = int(LEVEL.position.y)
	_camera.limit_right = int(LEVEL.end.x)
	_camera.limit_bottom = int(LEVEL.end.y)
	_pilot.add_child(_camera)
	for p: Vector3 in [Vector3(300, 200, 520), Vector3(1200, 1030, 1400)]:
		var w := Walker.new()
		w.position = Vector2(p.x, 499)
		w.patrol_min = p.y
		w.patrol_max = p.z
		add_child(w)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var back := Button.new()
	back.text = "<"
	back.focus_mode = Control.FOCUS_NONE
	back.position = Vector2(4, 4)
	back.custom_minimum_size = Vector2(44, 44)
	back.size = Vector2(44, 44)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://ui/main_menu.tscn"))
	root.add_child(back)

	_hp_label = _label(root, Vector2(56, 6))
	_pilot.hp_changed.connect(func(hp: int) -> void: _hp_label.text = "HP %d" % hp)
	_pilot.hp_changed.emit(_pilot.hp)
	_fps_label = _label(root, Vector2(0, 6))
	_fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_fps_label.offset_left = -70.0
	_fps_label.offset_right = -6.0
	_fps_label.offset_top = 6.0
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	if InputRouter.planet_scheme == InputRouter.PlanetScheme.STICK_BUTTONS:
		var stick := VirtualStick.new()
		stick.horizontal_only = false  # y is needed for "down"; pilot ignores y for walking
		stick.anchor_right = 0.4
		stick.anchor_bottom = 1.0
		stick.offset_top = 52.0
		root.add_child(stick)
		_button(root, &"jump", "JUMP", 64, 12, 12)
		_button(root, &"attack", "SHOOT", 48, 84, 14)
		_button(root, &"ability", "DASH", 40, 88, 72)
	else:
		var zones := TouchZones.new()
		root.add_child(zones)
		var dash := _button(root, &"ability", "DASH", 44, 12, 12)
		zones.ignore = [back, dash]
		zones.swipe_down.connect(_pilot.drop)


func _label(parent: Control, pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", 12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _button(parent: Control, action: StringName, text: String, s: float, right: float, bottom: float) -> TouchButton:
	var b := TouchButton.new()
	b.action = action
	b.label = text
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = -right - s
	b.offset_right = -right
	b.offset_top = -bottom - s
	b.offset_bottom = -bottom
	parent.add_child(b)
	return b
