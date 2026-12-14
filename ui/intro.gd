extends Control
## Three story beats over one continuous shot. Tap anywhere to advance; Skip jumps to the dock.

const CARDS: Array[String] = [
	"Mars Colony hangs on by a thread. Dust storms and ageing reactors leave no room for mistakes.",
	"You are its first long-range pilot, and the scout ship in the hangar is yours to fly.",
	"Beyond the red horizon a galaxy of moons, relays and wrecks is waiting. Time to leave Mars.",
]

const CPS := 45.0  # typing speed, characters per second

var _i := 0
var _tw: Tween  # text typing
var _st: Tween  # camera/ship transition of the current beat
var _world: Control  # everything Mars; its y is the camera
var _sky: TextureRect
var _rig: Node2D  # ship: sprite + flame
var _sprite: AnimatedSprite2D
var _flame: Node2D
var _bg: AnimBg
var _home: Vector2  # ship centre on the pad, in world coords
var _w := 480.0
var _cam := 70.0:  # world y offset: 70 = pad below the frame, 0 = pad in view, large = high above Mars
	set(v):
		_cam = v
		if _world:
			_world.position.y = v
			_sky.modulate.a = 1.0 - clampf((v - 75.0) / 100.0, 0.0, 1.0)  # Mars sky melts into space
var _text: Label
var _count: Label


func _ready() -> void:
	UiUtil.apply_settings()
	var box := UiUtil.safe_box(self)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	box.add_child(col)
	_text = UiUtil.label("")
	_text.add_theme_font_size_override("font_size", 14)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 340
	_text.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_text)
	_count = UiUtil.label("", &"Hint")
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_count)
	var skip := UiUtil.button("Skip", _finish, 64)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(skip)
	_build_world()
	_show()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		_next()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept"):
		_next()


func _next() -> void:
	if _st.is_running():  # tapping mid-transition plays it out instantly
		_st.custom_step(100.0)
	if _text.visible_ratio < 1.0:  # then a tap completes the typing
		_tw.kill()
		_text.visible_ratio = 1.0
		return
	_i += 1
	if _i >= CARDS.size():
		_finish()
	else:
		_show()


func _show() -> void:
	_text.text = CARDS[_i]
	_text.visible_ratio = 0.0
	if _tw:
		_tw.kill()
	_st = create_tween()
	var delay := 0.0  # text waits for the camera to settle
	match _i:
		0:
			_st.tween_property(self, "_cam", 62.0, 14.0)  # slow drift
		1:
			_st.tween_property(self, "_cam", 0.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			delay = 1.2
		2:
			_st.tween_method(_launch, 0.0, 1.0, 6.5)
			delay = 3.2
	_tw = create_tween()
	_tw.tween_interval(delay)
	_tw.tween_property(_text, "visible_ratio", 1.0, CARDS[_i].length() / CPS)
	_count.text = "%d / %d    tap to continue" % [_i + 1, CARDS.size()]


func _finish() -> void:
	SaveService.save_game()
	Scenes.go(get_tree(), Scenes.DOCK)


## One persistent world: space behind, Mars (sky, hills, pad, ship) on top. Only _cam and the ship move between beats.
func _build_world() -> void:
	var sz := get_viewport_rect().size
	_w = sz.x
	var stage := Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	add_child(stage)
	move_child(stage, 0)
	_bg = AnimBg.new()
	stage.add_child(_bg)
	_world = Control.new()  # origin = top-left of the screen at _cam 0; the ground line is y = 270
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_world)
	_sky = TextureRect.new()
	_sky.texture = Art.texture(&"mars_sky")
	_sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sky.stretch_mode = TextureRect.STRETCH_SCALE  # stretched upward so the sky is tall enough for the camera
	_sky.position = Vector2(0, -100)
	_sky.size = Vector2(sz.x, 370)
	_world.add_child(_sky)
	_scroll(&"mars_far", sz, 60.0)
	_scroll(&"mars_near", sz, 30.0)
	var pad := Art.sprite({&"p": &"landing_pad"})
	pad.position = Vector2(sz.x / 2.0 - 120.0, 256.0)
	_world.add_child(pad)
	_home = pad.position + Vector2(0, -28)
	_rig = Node2D.new()
	_rig.position = _home
	_world.add_child(_rig)
	_flame = Node2D.new()  # drawn behind the ship, palette colours
	_flame.position = Vector2(-22, 0)
	_flame.scale.x = 0.0
	_rig.add_child(_flame)
	var outer := _tri(Color("e45e20"), 5.0, 22.0)
	var inner := _tri(Color("eee279"), 2.5, 12.0)
	_flame.add_child(outer)
	_flame.add_child(inner)
	var flick := inner.create_tween().set_loops()
	flick.tween_property(inner, "scale:y", 0.6, 0.07)
	flick.tween_property(inner, "scale:y", 1.0, 0.07)
	_sprite = Art.sprite({&"parked": &"ship_parked", &"fly": &"ship_player"})
	_sprite.offset = Vector2(-24, -16)  # centred, so the parked -> flying swap never shifts
	_rig.add_child(_sprite)
	var bob := _sprite.create_tween().set_loops()
	bob.tween_property(_sprite, "position:y", -1.0, 1.2).set_trans(Tween.TRANS_SINE)
	bob.tween_property(_sprite, "position:y", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	var dim := ColorRect.new()  # keeps the text readable
	dim.color = Color(0.031, 0.047, 0.133, 0.4)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(dim)
	_cam = _cam  # apply the setter now the nodes exist


## Flame triangle pointing left from the origin.
func _tri(c: Color, half: float, len: float) -> Polygon2D:
	var p := Polygon2D.new()
	p.color = c
	p.polygon = PackedVector2Array([Vector2(0, -half), Vector2(0, half), Vector2(-len, 0)])
	return p


## Launch, p 0..1 (deterministic, so fast-forwarding lands exactly on the end state):
## ignite + shake, lift off nose-up, camera follows while Mars falls away, level out, fly off right.
func _launch(p: float) -> void:
	var ig := clampf(p / 0.12, 0.0, 1.0)
	_flame.scale.x = ig
	if p > 0.08:
		_sprite.animation = &"fly"  # swap hidden under flame and shake
		_sprite.play()
	var lift := ease(clampf((p - 0.1) / 0.45, 0.0, 1.0), 2.0)
	var follow := smoothstep(0.15, 0.7, p)
	var fly := ease(clampf((p - 0.72) / 0.28, 0.0, 1.0), 2.0)
	var pitch := smoothstep(0.2, 0.5, p) * (1.0 - smoothstep(0.7, 0.95, p))
	var shake := (1.0 - smoothstep(0.1, 0.5, p)) * ig * 1.2
	_bg.rush = 140.0 * follow * (1.0 - smoothstep(0.7, 1.0, p))
	_cam = 520.0 * follow
	var screen_y := _home.y - 150.0 * lift
	_rig.position = Vector2(_home.x + (_w + 80.0 - _home.x) * fly + randf_range(-1, 1) * shake, screen_y - _cam + randf_range(-1, 1) * shake)
	_rig.rotation = -1.0 * pitch


## Bottom-aligned horizontally tiling strip that loops one tile per `secs`.
func _scroll(id: StringName, sz: Vector2, secs: float) -> void:
	var t := TextureRect.new()
	var h := float(Art.texture(id).get_height())
	t.texture = Art.texture(id)
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.size = Vector2(sz.x + 480.0, h)
	t.position = Vector2(0, sz.y - h)
	_world.add_child(t)
	var tw := t.create_tween().set_loops()
	tw.tween_property(t, "position:x", -480.0, secs)
	tw.tween_callback(func() -> void: t.position.x = 0.0)
