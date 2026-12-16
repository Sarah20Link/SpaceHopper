extends VBoxContainer
## Settings panel: planet control scheme and SFX volume. Instance via UiUtil.overlay; emits closed.

signal closed

const DESC := [
	"A: thumb stick on the left, jump / attack / ability buttons on the right.",
	"B: hold the left or right side to walk, tap to attack, swipe up to jump, swipe down to drop.",
]

var _desc: Label
var _ads_btn: Button
var _confirm: VBoxContainer


func _ready() -> void:
	custom_minimum_size.x = 300
	add_theme_constant_override("separation", 6)
	add_child(UiUtil.label("Settings", &"Heading"))
	add_child(UiUtil.label("Planet controls"))
	var row := HBoxContainer.new()
	var group := ButtonGroup.new()
	var cur: int = GameState.settings.get("planet_scheme", 0)
	for i in 2:
		var b := UiUtil.button("Scheme " + "AB"[i], _set_scheme.bind(i), 80)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == cur
		row.add_child(b)
	add_child(row)
	_desc = UiUtil.label(DESC[cur], &"Hint")
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size.y = 24
	add_child(_desc)
	var flags := HBoxContainer.new()  # one row keeps the panel short on small phones
	flags.add_theme_constant_override("separation", 6)
	add_child(flags)
	for pair: Array in [["Left-handed", "left_handed"], ["Show FPS", "show_fps"]]:
		var c := CheckBox.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.text = pair[0]
		c.custom_minimum_size.y = UiUtil.MIN_TOUCH
		c.button_pressed = GameState.settings.get(pair[1], false) == true
		c.toggled.connect(_set_flag.bind(pair[1]))
		flags.add_child(c)
	add_child(UiUtil.label("SFX volume"))
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.value = GameState.settings.get("sfx_volume", 1.0)
	s.custom_minimum_size.y = MIN_H
	s.value_changed.connect(_set_volume)
	s.drag_ended.connect(func(_changed: bool) -> void: _commit())
	add_child(s)
	add_child(UiUtil.label("No tracking. Ads: after missions and on menus.", &"Hint"))
	_ads_btn = UiUtil.button("", _ask_ads)
	_ads_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Monetization.privacy_options_required():
		add_child(UiUtil.button("Privacy options", Monetization.show_privacy_options))
	var bottom := HBoxContainer.new()
	bottom.add_child(_ads_btn)
	bottom.add_child(UiUtil.button("Close", _close, 80))
	add_child(bottom)
	_confirm = VBoxContainer.new()  # replaces the whole body while open: the panel must fit 270 px
	var msg := UiUtil.label("Mock purchase: nothing is charged. The real purchase (" + Monetization.AD_FREE_PRICE + ") comes later through the store. This only switches the pretend ads off.", &"Hint")
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm.add_child(msg)
	var yn := HBoxContainer.new()
	yn.add_child(UiUtil.button("OK", _toggle_ads, 80))
	yn.add_child(UiUtil.button("Cancel", _show_body.bind(true), 80))
	_confirm.add_child(yn)
	add_child(_confirm)
	_show_body(true)
	_update_ads()


const MIN_H := 24.0


func _close() -> void:
	_commit()  # catches keyboard slider changes, which fire no drag_ended
	closed.emit()


func _update_ads() -> void:
	_ads_btn.text = "Ads removed (mock): tap to restore" if GameState.ad_free else "Remove ads - %s (mock)" % Monetization.AD_FREE_PRICE


func _show_body(on: bool) -> void:
	for c in get_children():
		c.visible = c == get_child(0) or (c != _confirm) == on  # heading always


func _ask_ads() -> void:
	_show_body(false)


func _toggle_ads() -> void:
	Monetization.set_ad_free(not GameState.ad_free)
	_show_body(true)
	_update_ads()
	_commit()


func _set_scheme(i: int) -> void:
	GameState.settings["planet_scheme"] = i
	_desc.text = DESC[i]
	_commit()


func _set_flag(on: bool, key: String) -> void:
	GameState.settings[key] = on
	_commit()


func _set_volume(v: float) -> void:
	GameState.settings["sfx_volume"] = v
	UiUtil.apply_settings()


func _commit() -> void:
	UiUtil.apply_settings()
	if GameState.in_progress:  # never write a blank state over an existing save
		SaveService.save_game()
