class_name UiUtil
extends RefCounted
## Small shared helpers for the meta screens.

const MIN_TOUCH := 32.0


static func background(root: Control, id: StringName) -> void:
	var t := TextureRect.new()
	t.texture = Art.texture(id)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(t)


## Full-rect margin container inset by the platform safe area (at least 6px).
static func safe_box(root: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vis := root.get_viewport().get_visible_rect()
	var sa := Platform.safe_area()
	m.add_theme_constant_override("margin_left", maxi(6, ceili(sa.position.x - vis.position.x)))
	m.add_theme_constant_override("margin_top", maxi(6, ceili(sa.position.y - vis.position.y)))
	m.add_theme_constant_override("margin_right", maxi(6, ceili(vis.end.x - sa.end.x)))
	m.add_theme_constant_override("margin_bottom", maxi(6, ceili(vis.end.y - sa.end.y)))
	root.add_child(m)
	return m


static func button(text: String, cb: Callable, min_w: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, MIN_TOUCH)
	b.pressed.connect(cb)
	return b


static func label(text: String, variation: StringName = &"") -> Label:
	var l := Label.new()
	l.text = text
	if variation != &"":
		l.theme_type_variation = variation
	return l


## Dimmed modal layer holding `content` in a centred panel. Free the returned node to close.
static func overlay(root: Control, content: Control) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.031, 0.047, 0.133, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(c)
	var p := PanelContainer.new()
	p.add_child(content)
	c.add_child(p)
	root.add_child(dim)
	return dim


## Push saved settings to the engine: SFX volume on Master, planet scheme and handedness on the router, FPS overlay.
static func apply_settings() -> void:
	var v: float = GameState.settings.get("sfx_volume", 1.0)
	AudioServer.set_bus_volume_db(0, maxf(linear_to_db(v), -80.0))
	InputRouter.planet_scheme = int(GameState.settings.get("planet_scheme", 0))
	InputRouter.left_handed = GameState.settings.get("left_handed", false) == true
	Platform.set_fps_visible(GameState.settings.get("show_fps", false) == true)
