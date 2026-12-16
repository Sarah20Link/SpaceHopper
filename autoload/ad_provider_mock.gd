extends Node
## MOCK ad provider: the only thing a real AdMob plugin has to replace (same 5 members).
## Monetization owns all rules (caps, ad_free, timing); this only shows things. No SDK, no network.

signal finished(completed: bool)

const AdMock := preload("res://ui/ad_mock.gd")
## Mock banner strip. Real AdMob banner is 320x50 dp; ~0.6 of that in 480x270 viewport px.
const BANNER := Vector2(200, 24)

var _ad: Control
var _banner: Control


func is_busy() -> bool:
	return _ad != null


func show_rewarded() -> void:
	_show(false)


func show_interstitial() -> void:
	_show(true)


func _show(interstitial: bool) -> void:
	_ad = AdMock.new()
	_ad.interstitial = interstitial
	_ad.done.connect(_on_done)
	_layer_node(100).add_child(_ad)


func _on_done(completed: bool) -> void:
	_ad.queue_free()
	_ad = null
	finished.emit(completed)


func show_banner() -> void:
	if _banner == null:
		var r := ColorRect.new()
		r.color = Color(0.1, 0.12, 0.2, 0.95)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		r.offset_left = -BANNER.x / 2.0
		r.offset_right = BANNER.x / 2.0
		r.offset_top = -BANNER.y
		r.offset_bottom = 0
		var t := UiUtil.label("Ad (mock banner)", &"Hint")
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		r.add_child(t)
		_banner = r
		_layer_node(90).add_child(r)
	_banner.show()


func hide_banner() -> void:
	if _banner != null:
		_banner.hide()


func _layer_node(layer: int) -> CanvasLayer:
	# one layer per z: banner 90 sits under fullscreen ads 100
	var n := get_node_or_null("L%d" % layer) as CanvasLayer
	if n == null:
		n = CanvasLayer.new()
		n.name = "L%d" % layer
		n.layer = layer
		n.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(n)
	return n
