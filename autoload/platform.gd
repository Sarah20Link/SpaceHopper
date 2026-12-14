extends Node
## Platform glue: save on pause/close, release stuck input, safe area.

## App paused or lost focus: inputs are released; gameplay scenes open their pause menu.
signal suspended


var _fps: Label


func _process(_d: float) -> void:
	if _fps and _fps.visible:
		_fps.text = str(Engine.get_frames_per_second())


## Small top-centre FPS counter on a high CanvasLayer, so no scene has to know about it.
func set_fps_visible(on: bool) -> void:
	if on and _fps == null:
		var layer := CanvasLayer.new()
		layer.layer = 128
		_fps = Label.new()
		_fps.add_theme_font_size_override("font_size", 8)
		_fps.modulate.a = 0.6
		_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_fps.size = Vector2(60, 12)
		layer.add_child(_fps)
		add_child(layer)
		get_viewport().size_changed.connect(_place_fps)
	if _fps:
		_fps.visible = on
		_place_fps()


func _place_fps() -> void:
	var sa := safe_area()
	_fps.position = Vector2(sa.get_center().x - 30.0, sa.position.y + 1.0)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if GameState.in_progress:
			SaveService.save_game()
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		for a in InputMap.get_actions():
			Input.action_release(a)
		InputRouter.touch_move = Vector2.ZERO
		InputRouter.take_drag_delta()
		suspended.emit()


## Usable (notch-free) area in viewport coordinates. Full rect on desktop.
func safe_area() -> Rect2:
	var vis := get_viewport().get_visible_rect()
	if not OS.has_feature("mobile"):
		return vis
	var win := Vector2(get_window().size)
	var sa := Rect2(DisplayServer.get_display_safe_area())
	var k := vis.size / win
	var r := Rect2((sa.position - Vector2(get_window().position)) * k + vis.position, sa.size * k)
	return r.intersection(vis)
