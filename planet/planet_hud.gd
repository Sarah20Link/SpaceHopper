class_name PlanetHud
extends CanvasLayer
## HP icons, RP/iron, boss bar, banner, pause panel and the touch controls for GameState.settings.planet_scheme.

signal board_pressed
signal leave_requested
signal drop_requested

const TOUCH := 44.0

var _root := Control.new()
var _hp_row := HBoxContainer.new()
var _rp := Label.new()
var _iron := Label.new()
var _boss_bar := ProgressBar.new()
var _banner := Label.new()
var _board := Button.new()
var _pause_btn := Button.new()
var _pause_panel := PanelContainer.new()
var _stick: VirtualStick
var _zones: TouchZones
var _buttons: Dictionary = {}  ## action -> TouchButton
var _max_hp := 0
var _banner_tween: Tween


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = load(Art.path(&"font_lato_bold"))
	theme.default_font_size = 12
	_root.theme = theme
	add_child(_root)
	_build_status()
	_build_controls()
	_build_overlays()
	get_viewport().size_changed.connect(_layout)
	GameState.changed.connect(_refresh_stats)
	_refresh_stats()
	_layout()


func _exit_tree() -> void:
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"back"):
		_set_paused(not get_tree().paused)


func set_hp(hp: int, max_hp: int) -> void:
	if max_hp != _max_hp:
		_max_hp = max_hp
		for c in _hp_row.get_children():
			c.queue_free()
		for i in max_hp:
			var t := TextureRect.new()
			t.texture = Art.texture(&"icon_hull")
			t.custom_minimum_size = Vector2(16, 16)
			_hp_row.add_child(t)
	for i in _hp_row.get_child_count():
		(_hp_row.get_child(i) as Control).modulate = Color.WHITE if i < hp else Color(1, 1, 1, 0.25)


func set_boss(hp: int, max_hp: int, shown: bool) -> void:
	_boss_bar.visible = shown
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp


func set_at_ship(at_ship: bool) -> void:
	_board.visible = at_ship


func banner(text: String, seconds := 3.0) -> void:
	_banner.text = text
	_banner.modulate.a = 1.0
	_banner.visible = true
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_interval(seconds)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)


func _refresh_stats() -> void:
	_rp.text = str(GameState.rp)
	_iron.text = str(GameState.materials.get(&"iron", 0))


func _icon(id: StringName) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Art.texture(id)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _build_status() -> void:
	_hp_row.add_theme_constant_override("separation", 1)
	_hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hp_row)
	var stats := HBoxContainer.new()
	stats.name = "Stats"
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair: Array in [[&"icon_rp", _rp], [&"icon_iron", _iron]]:
		stats.add_child(_icon(pair[0]))
		var l: Label = pair[1]
		l.custom_minimum_size.x = 34
		stats.add_child(l)
	_root.add_child(stats)
	_boss_bar.show_percentage = false
	_boss_bar.visible = false
	_boss_bar.custom_minimum_size = Vector2(180, 8)
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_boss_bar)
	_banner.visible = false
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 4)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_banner)


func _build_controls() -> void:
	_pause_btn.icon = Art.texture(&"icon_pause")
	_pause_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.pressed.connect(_set_paused.bind(true))
	_root.add_child(_pause_btn)
	_board.text = "Board"
	_board.focus_mode = Control.FOCUS_NONE
	_board.visible = false
	_board.pressed.connect(board_pressed.emit)
	_root.add_child(_board)
	var actions: Array[StringName] = [&"ability"]
	if int(GameState.settings.get("planet_scheme", 0)) == InputRouter.PlanetScheme.STICK_BUTTONS:
		_stick = VirtualStick.new()
		_stick.ring = Art.texture(&"touch_circle")
		_root.add_child(_stick)
		actions = [&"jump", &"attack", &"ability"]
	else:
		_zones = TouchZones.new()
		_zones.swipe_down.connect(drop_requested.emit)
		_root.add_child(_zones)
		_zones.ignore = [_pause_btn, _board]
	var icons := {&"jump": &"icon_jump", &"attack": &"icon_attack", &"ability": &"icon_dash"}
	for a in actions:
		var b := TouchButton.new()
		b.action = a
		b.circle = Art.texture(&"touch_circle")
		b.icon = Art.texture(icons[a])
		_root.add_child(b)
		_buttons[a] = b
		if _zones:
			_zones.ignore.append(b)


func _build_overlays() -> void:
	_pause_panel.visible = false
	var box := VBoxContainer.new()
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for pair: Array in [["Resume", _set_paused.bind(false)], ["Back to ship", leave_requested.emit]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(140, TOUCH)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(pair[1])
		box.add_child(b)
	_pause_panel.add_child(box)
	_root.add_child(_pause_panel)


func pause() -> void:
	_set_paused(true)


func _set_paused(on: bool) -> void:
	if on:  # let go of everything held so nothing sticks while paused
		InputRouter.touch_move = Vector2.ZERO
		for a: StringName in [&"jump", &"attack", &"ability"]:
			InputRouter.set_action(a, false)
	get_tree().paused = on
	_pause_panel.visible = on


## Everything is placed inside Platform.safe_area().
func _layout() -> void:
	var sa := Platform.safe_area()
	var vp := get_viewport().get_visible_rect().size
	_hp_row.position = sa.position + Vector2(6, 6)
	_root.get_node("Stats").position = sa.position + Vector2(6, 24)
	_pause_btn.size = Vector2(TOUCH, TOUCH)
	_pause_btn.position = Vector2(sa.end.x - TOUCH - 6, sa.position.y + 6)
	_boss_bar.position = Vector2(vp.x / 2.0 - 90.0, sa.position.y + 10)
	_banner.size = Vector2(vp.x, 20)
	_banner.position = Vector2(0, sa.position.y + 56)
	_board.size = Vector2(90, TOUCH)
	_board.position = Vector2(vp.x / 2.0 - 45.0, sa.end.y - TOUCH - 10)
	_pause_panel.position = (vp - Vector2(160, 130)) / 2.0
	var br := sa.end - Vector2(8, 8)
	if _stick:
		_stick.size = Vector2(sa.size.x * 0.4, sa.size.y - 56)
		_stick.position = Vector2(_mx(sa, sa.position.x, _stick.size.x), sa.position.y + 56)
		_place(&"jump", br - Vector2(52, 52), 52)
		_place(&"attack", br - Vector2(52 + 56, 46), 46)
		_place(&"ability", br - Vector2(48 + 6, 52 + 52), 48)
	else:
		_place(&"ability", br - Vector2(TOUCH, TOUCH), TOUCH)


func _place(action: StringName, pos: Vector2, s: float) -> void:
	var b: TouchButton = _buttons[action]
	b.position = Vector2(_mx(Platform.safe_area(), pos.x, s) if _stick else pos.x, pos.y)
	b.size = Vector2(s, s)


## x of a width-w item whose right-handed x (relative to the screen origin) is `x`, mirrored inside `sa` when left-handed.
func _mx(sa: Rect2, x: float, w: float) -> float:
	return sa.position.x + sa.end.x - x - w if InputRouter.left_handed else x
