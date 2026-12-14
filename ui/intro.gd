extends Control
## Three story cards. Tap anywhere to advance; Skip jumps to the dock.

const CARDS: Array[String] = [
	"Mars Colony hangs on by a thread. Dust storms and ageing reactors leave no room for mistakes.",
	"You are its first long-range pilot, and the scout ship in the hangar is yours to fly.",
	"Beyond the red horizon a galaxy of moons, relays and wrecks is waiting. Time to leave Mars.",
]

var _i := 0
var _text: Label
var _count: Label


func _ready() -> void:
	UiUtil.apply_settings()
	UiUtil.background(self, &"space_far")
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
	_i += 1
	if _i >= CARDS.size():
		_finish()
	else:
		_show()


func _show() -> void:
	_text.text = CARDS[_i]
	_count.text = "%d / %d    tap to continue" % [_i + 1, CARDS.size()]


func _finish() -> void:
	SaveService.save_game()
	Scenes.go(get_tree(), Scenes.DOCK)
