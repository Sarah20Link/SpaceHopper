class_name AnimBg
extends Control
## Calm animated space backdrop: two tiled layers drifting at different speeds plus twinkling stars.
## Layers are oversized by one tile and wrapped, so any aspect ratio stays gap-free.

const TILE := Vector2(480, 270)
const STARS := 16

var _layers: Array[TextureRect] = []
var _vels: Array[Vector2] = [Vector2(-5, -1), Vector2(-11, -2)]
var _offs: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var rush := 0.0  # extra downward scroll in px/s (the intro launch uses it for a sense of climbing)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	for id: StringName in [&"space_far", &"space_nebula"]:
		var t := TextureRect.new()
		t.texture = Art.texture(id)
		t.stretch_mode = TextureRect.STRETCH_TILE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
		_layers.append(t)
	_layers[1].modulate.a = 0.45  # calm behind the logo; flight uses 0.35
	var sz := get_viewport_rect().size
	for i in STARS:
		var s := ColorRect.new()
		s.size = Vector2(2, 2) if i % 4 == 0 else Vector2.ONE
		s.position = Vector2(randf() * sz.x, randf() * sz.y)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.modulate.a = 0.1
		add_child(s)
		var tw := s.create_tween().set_loops()
		tw.tween_interval(randf() * 3.0)
		tw.tween_property(s, "modulate:a", 1.0, 1.0 + randf()).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "modulate:a", 0.1, 1.0 + randf()).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	for i in _layers.size():
		_offs[i] += (_vels[i] - Vector2(0, rush * (0.5 + i * 0.5))) * delta
		_offs[i] = Vector2(wrapf(_offs[i].x, 0.0, TILE.x), wrapf(_offs[i].y, 0.0, TILE.y))
		_layers[i].size = size + TILE
		_layers[i].position = -_offs[i]
