extends Node
## Platform glue: save on pause/close, safe area.


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if GameState.in_progress:
			SaveService.save_game()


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
