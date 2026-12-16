extends Control
## Full-screen mock ad. Rewarded: countdown, then Close grants the reward; skip before = nothing.
## Interstitial: no skip, Close appears after the countdown.

signal done(completed: bool)

var interstitial := false  ## set before adding to the tree
var _left: float = 0.0
var _info: Label
var _btn: Button


func _ready() -> void:
	_left = GameState.balance.ad_interstitial_seconds if interstitial else GameState.balance.ad_mock_seconds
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
	var t := UiUtil.label("Ad (mock interstitial)" if interstitial else "Sponsored message (mock)", &"Heading")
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
	if interstitial:
		_info.text = "Closes in %d s" % ceili(_left) if _left > 0.0 else "Thanks for playing."
		_btn.text = "Close"
		_btn.disabled = _left > 0.0
		return
	_info.text = "Reward in %d s" % ceili(_left) if _left > 0.0 else "Thanks for watching."
	_btn.text = "Skip (no reward)" if _left > 0.0 else "Close"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):  # Android back
		_close()


func _close() -> void:
	if interstitial and _left > 0.0:
		return  # Android back too: no early exit
	set_process(false)
	done.emit(_left <= 0.0)
