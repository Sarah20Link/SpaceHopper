extends VBoxContainer
## Closing cards, same tap-to-advance typing as the intro. Emits `done` after the last card (or Skip).

signal done

const CARDS: Array[String] = [
	"Mars, Kryo and Verdance each fly a colony flag. The long dark between them is a road now.",
	"The Mars Colony no longer hangs on by a thread. It sends ships, and they come home.",
	"Somewhere past the black hole another light is blinking. The hopper's journey continues...",
]
const CPS := 45.0

var _i := 0
var _tw: Tween
var _text: Label
var _count: Label


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_text = UiUtil.label("")
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(320, 60)
	add_child(_text)
	_count = UiUtil.label("", &"Hint")
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_count)
	var b := UiUtil.button("Continue", next, 90)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(b)
	_show()


## Completes the typing, or moves to the next card.
func next() -> void:
	if _text.visible_ratio < 1.0:
		_tw.kill()
		_text.visible_ratio = 1.0
		return
	_i += 1
	if _i >= CARDS.size():
		done.emit()
	else:
		_show()


func _show() -> void:
	_text.text = CARDS[_i]
	_text.visible_ratio = 0.0
	_tw = create_tween()
	_tw.tween_property(_text, "visible_ratio", 1.0, CARDS[_i].length() / CPS)
	_count.text = "%d / %d" % [_i + 1, CARDS.size()]
