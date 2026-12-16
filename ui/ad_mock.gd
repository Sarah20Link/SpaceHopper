extends Control
## Full-screen mock ad: 3 s countdown, then Close grants the reward. Skip before that grants nothing.

signal done(completed: bool)

var _left: float = GameState.balance.ad_mock_seconds
var _info: Label
var _btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.08, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	c.add_child(v)
	var t := UiUtil.label("Sponsored message (mock)", &"Heading")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_info = UiUtil.label("")
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_info)
	_btn = UiUtil.button("", _close, 140)
	v.add_child(_btn)
	_update()


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	_update()


func _update() -> void:
	_info.text = "Reward in %d s" % ceili(_left) if _left > 0.0 else "Thanks for watching."
	_btn.text = "Skip (no reward)" if _left > 0.0 else "Close"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):  # Android back
		_close()


func _close() -> void:
	set_process(false)
	done.emit(_left <= 0.0)
