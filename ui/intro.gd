extends Control
## Three story cards. Tap anywhere to advance; Skip jumps to the dock.

const CARDS: Array[String] = [
	"Mars Colony hangs on by a thread. Dust storms and ageing reactors leave no room for mistakes.",
	"You are its first long-range pilot, and the scout ship in the hangar is yours to fly.",
	"Beyond the red horizon a galaxy of moons, relays and wrecks is waiting. Time to leave Mars.",
]

const CPS := 45.0  # typing speed, characters per second

var _i := 0
var _stage: Control
var _tw: Tween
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
	_show()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		_next()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept"):
		_next()


func _next() -> void:
	if _text.visible_ratio < 1.0:  # first tap completes the typing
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
	_tw = create_tween()
	_tw.tween_property(_text, "visible_ratio", 1.0, CARDS[_i].length() / CPS)
	_build_stage()
	_count.text = "%d / %d    tap to continue" % [_i + 1, CARDS.size()]


func _finish() -> void:
	SaveService.save_game()
	Scenes.go(get_tree(), Scenes.DOCK)


## Per-card animated scene behind the text; tweens die with the stage when it is freed.
func _build_stage() -> void:
	if _stage:
		_stage.queue_free()
	_stage = Control.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	add_child(_stage)
	move_child(_stage, 0)
	var sz := get_viewport_rect().size
	if _i == 2:
		_stage.add_child(AnimBg.new())
		var ship := Art.sprite({&"fly": &"ship_player"})
		ship.scale = Vector2(2, 2)
		ship.position = Vector2(-60, 50)
		_stage.add_child(ship)
		var tw := ship.create_tween()
		tw.tween_property(ship, "position:x", sz.x + 60, 6.0).set_trans(Tween.TRANS_SINE)
		var bob := ship.create_tween().set_loops()
		bob.tween_property(ship, "position:y", 56.0, 0.9).set_trans(Tween.TRANS_SINE)
		bob.tween_property(ship, "position:y", 44.0, 0.9).set_trans(Tween.TRANS_SINE)
	else:
		var sky := TextureRect.new()
		sky.texture = Art.texture(&"mars_sky")
		sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		sky.pivot_offset = sz / 2.0
		_stage.add_child(sky)
		var zoom := sky.create_tween()  # slow push-in
		zoom.tween_property(sky, "scale", Vector2(1.1, 1.1), 14.0)
		_scroll(&"mars_far", sz, 60.0)
		_scroll(&"mars_near", sz, 30.0)
		if _i == 1:
			var pad := Art.sprite({&"p": &"landing_pad"})
			pad.position = Vector2(sz.x / 2.0 - 120.0, sz.y - 14.0)
			_stage.add_child(pad)
			var ship := Art.sprite({&"s": &"ship_parked"})
			ship.position = pad.position + Vector2(0, -15)
			_stage.add_child(ship)
			var bob := ship.create_tween().set_loops()
			bob.tween_property(ship, "position:y", ship.position.y - 1.0, 1.2).set_trans(Tween.TRANS_SINE)
			bob.tween_property(ship, "position:y", ship.position.y, 1.2).set_trans(Tween.TRANS_SINE)
	var dim := ColorRect.new()  # keeps the text readable
	dim.color = Color(0.031, 0.047, 0.133, 0.4)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(dim)


## Bottom-aligned horizontally tiling strip that loops one tile per `secs`.
func _scroll(id: StringName, sz: Vector2, secs: float) -> void:
	var t := TextureRect.new()
	var h := float(Art.texture(id).get_height())
	t.texture = Art.texture(id)
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.size = Vector2(sz.x + 480.0, h)
	t.position = Vector2(0, sz.y - h)
	_stage.add_child(t)
	var tw := t.create_tween().set_loops()
	tw.tween_property(t, "position:x", -480.0, secs)
	tw.tween_callback(func() -> void: t.position.x = 0.0)
