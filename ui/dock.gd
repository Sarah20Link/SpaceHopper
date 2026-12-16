extends Control
## Ship screen for GameState.location: repair, builder, explore, launch.

const SETTINGS := preload("res://ui/settings.tscn")
const ENDING := preload("res://ui/ending.gd")
const SKIES := {&"mars_dock": &"mars_sky", &"ice_dock": &"kryo_sky", &"verdant_dock": &"verdance_sky"}
const SLOT_NAMES: Array[String] = ["Hull", "Engine", "Weapon", "Shield", "Paint"]

var _rp: Label
var _iron: Label
var _ice: Label
var _bio: Label
var _bar: ProgressBar
var _bar_text: Label
var _repair_box: VBoxContainer
var _build_box: VBoxContainer
var _slot_list: VBoxContainer
var _slot := PartData.Slot.HULL
# repair widgets
var _full_msg: Label
var _amount_row: HBoxContainer
var _slider: HSlider
var _amount_text: Label
var _pay: Array[Button] = []
var _pay_msg: Array[Label] = []
var _ad_btn: Button


func _ready() -> void:
	UiUtil.apply_settings()
	UiUtil.background(self, SKIES.get(GameState.location, &"space_far"))
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 4)
	var box := UiUtil.safe_box(self)
	Monetization.banner_for(box)
	box.add_child(page)
	page.add_child(_header())
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	page.add_child(body)
	body.add_child(_left())
	body.add_child(_right())
	GameState.changed.connect(_refresh)
	Monetization.reward_granted.connect(_on_reward)
	_refresh()
	if GameState.all_claimed() and not GameState.get_flag(&"ending_seen"):
		_ending()


func _ending() -> void:
	GameState.set_flag(&"ending_seen")
	SaveService.save_game()
	var e: VBoxContainer = ENDING.new()
	var ov := UiUtil.overlay(self, e)
	e.done.connect(ov.queue_free)


func _icon(id: StringName) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Art.texture(id)
	t.custom_minimum_size = Vector2(16, 16)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return t


func _header() -> Control:
	var p := PanelContainer.new()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	h.add_child(_icon(&"icon_rp"))
	_rp = UiUtil.label("")
	_rp.custom_minimum_size.x = 30
	h.add_child(_rp)
	h.add_child(_icon(&"icon_iron"))
	_iron = UiUtil.label("")
	_iron.custom_minimum_size.x = 20
	h.add_child(_iron)
	h.add_child(_icon(&"icon_ice"))
	_ice = UiUtil.label("")
	_ice.custom_minimum_size.x = 20
	h.add_child(_ice)
	h.add_child(_icon(&"icon_bio"))
	_bio = UiUtil.label("")
	_bio.custom_minimum_size.x = 20
	h.add_child(_bio)
	h.add_child(_icon(&"icon_shield"))
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(56, 14)
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar_text = UiUtil.label("")
	_bar_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bar.add_child(_bar_text)
	h.add_child(_bar)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(gap)
	var s := UiUtil.button("Settings", _settings, 74)
	s.icon = Art.texture(&"icon_settings")
	h.add_child(s)
	var m := UiUtil.button("Menu", _menu, 60)
	m.icon = Art.texture(&"icon_back")
	h.add_child(m)
	return p


func _left() -> Control:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = 132
	c.add_theme_constant_override("separation", 4)
	var name_l := UiUtil.label(RouteData.DOCK_NAMES[RouteData.safe_dock(GameState.location)], &"Heading")
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(name_l)
	var claims := HBoxContainer.new()
	claims.alignment = BoxContainer.ALIGNMENT_CENTER
	for pid in GameState.claimed:
		var ic := _icon(StringName("planet_" + pid))
		ic.tooltip_text = "%s claimed" % String(pid).capitalize()
		claims.add_child(ic)
	if not GameState.claimed.is_empty():
		claims.add_child(UiUtil.label("Claimed", &"Hint"))
	c.add_child(claims)
	var stage := Control.new()
	stage.custom_minimum_size.y = 84
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pad := _sprite(&"landing_pad", Vector2(66, 78))
	var ship := _sprite(GameState.ship_art(true), Vector2(66, 78) + (Vector2(Art.entry(&"landing_pad")["ship_rest"][0], 0) - Vector2(32, 15)) * 2.0)
	stage.add_child(pad)
	stage.add_child(ship)
	_tint_ship(ship)
	GameState.changed.connect(_tint_ship.bind(ship))
	c.add_child(stage)
	var explore := UiUtil.button("Explore", _explore)
	explore.visible = PlanetData.for_dock(GameState.location) != null
	c.add_child(explore)
	if not explore.visible:
		var n := UiUtil.label("No landing site surveyed yet", &"Hint")
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(n)
	var launch := UiUtil.button("Launch", _launch)
	launch.icon = Art.texture(&"icon_launch")
	c.add_child(launch)
	return c


## Same paint tint as in flight (flight.gd _build_ship), so equipping paint shows here.
func _tint_ship(ship: Sprite2D) -> void:  # bound method: auto-disconnects when the dock is freed
	ship.texture = Art.texture(GameState.ship_art(true))
	ship.modulate = Color.WHITE.lerp(GameState.ship_stats().paint_color, 0.25)


func _sprite(id: StringName, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Art.texture(id)
	s.centered = false
	var pv: Array = Art.entry(id)["pivot"]
	s.offset = -Vector2(pv[0], pv[1])
	s.position = pos
	s.scale = Vector2(2, 2)
	return s


func _right() -> Control:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var tabs := HBoxContainer.new()
	var g := ButtonGroup.new()
	for t: Array in [["Repair", &"icon_repair"], ["Build", &"icon_build"]]:
		var b := UiUtil.button(t[0], _tab.bind(t[0] == "Repair"), 90)
		b.icon = Art.texture(t[1])
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = t[0] == "Repair"
		tabs.add_child(b)
	v.add_child(tabs)
	_repair_box = _make_repair()
	_build_box = _make_build()
	_build_box.hide()
	v.add_child(_repair_box)
	v.add_child(_build_box)
	return p


func _tab(repair: bool) -> void:
	_repair_box.visible = repair
	_build_box.visible = not repair


# --- Repair ---------------------------------------------------------------

func _make_repair() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_full_msg = UiUtil.label("Shield is fully charged.")
	v.add_child(_full_msg)
	_amount_row = HBoxContainer.new()
	_amount_row.add_theme_constant_override("separation", 6)
	_amount_row.add_child(UiUtil.label("Repair"))
	_slider = HSlider.new()
	_slider.min_value = 1
	_slider.max_value = 1  # first _refresh sees it as "full" and follows the max
	_slider.value = 1
	_slider.step = 1
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.custom_minimum_size.y = 24
	_slider.value_changed.connect(func(_v: float) -> void: _update_repair())
	_amount_row.add_child(_slider)
	_amount_text = UiUtil.label("")
	_amount_text.custom_minimum_size.x = 56
	_amount_row.add_child(_amount_text)
	_amount_row.add_child(UiUtil.button("Full", func() -> void: _slider.value = _slider.max_value, 44))
	v.add_child(_amount_row)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 8)
	for use_rp in [false, true]:
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := UiUtil.button("", _repair.bind(use_rp))
		var m := UiUtil.label("", &"Hint")
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.add_child(b)
		c.add_child(m)
		cols.add_child(c)
		_pay.append(b)
		_pay_msg.append(m)
	v.add_child(cols)
	_ad_btn = UiUtil.button("", func() -> void: Monetization.show_rewarded(&"repair"))
	v.add_child(_ad_btn)
	return v


func _on_reward(kind: StringName) -> void:
	if kind == &"repair":
		GameState.restore_shield(GameState.balance.ad_repair_fraction)
		SaveService.save_game()


func _points() -> float:
	return minf(_slider.value, GameState.ship_stats().shield_max - GameState.shield)


func _update_repair() -> void:
	var missing: float = GameState.ship_stats().shield_max - GameState.shield
	var full := missing <= 0.0
	_full_msg.visible = full
	_amount_row.visible = not full
	_pay[0].get_parent().get_parent().visible = not full
	_ad_btn.visible = not full and Monetization.can_offer(&"repair")
	_ad_btn.text = "%s restore %d%% shield" % ["Optional:" if GameState.ad_free else "Watch a short ad:", roundi(GameState.balance.ad_repair_fraction * 100)]
	if full:
		return
	_amount_text.text = "%d / %d" % [roundi(_slider.value), ceili(missing)]
	for i in 2:
		var cost := GameState.shield_repair_cost(_points(), i == 1)
		var ok := GameState.can_afford(cost)
		_pay[i].text = "Repair for %s" % cost_text(cost)
		_pay[i].disabled = not ok
		_pay_msg[i].theme_type_variation = &"" if ok else &"Warn"
		_pay_msg[i].text = (("Costs more than iron" if i == 1 else "") if ok else shortage_text(cost))


func _repair(use_rp: bool) -> void:
	if GameState.repair_shield(_points(), use_rp):
		SaveService.save_game()


# --- Builder --------------------------------------------------------------

func _make_build() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	var g := ButtonGroup.new()
	for i in SLOT_NAMES.size():
		var b := UiUtil.button(SLOT_NAMES[i], _pick_slot.bind(i), 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = i == 0
		row.add_child(b)
	v.add_child(row)
	_slot_list = VBoxContainer.new()
	_slot_list.add_theme_constant_override("separation", 4)
	v.add_child(_slot_list)
	return v


func _pick_slot(i: int) -> void:
	_slot = i as PartData.Slot
	_refresh_build()


func _refresh_build() -> void:
	for c in _slot_list.get_children():
		_slot_list.remove_child(c)
		c.queue_free()
	var cur := GameState.part(_slot)
	var parts := GameState.all_parts().filter(func(p: PartData) -> bool: return p.slot == _slot)
	parts.sort_custom(func(a: PartData, b: PartData) -> bool: return a.id < b.id)
	for p: PartData in parts:
		var owned := p.id in GameState.owned_parts
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 0)
		info.add_child(UiUtil.label(p.display_name if owned else "%s  (%s)" % [p.display_name, cost_text(p.cost)], &"Heading"))
		info.add_child(UiUtil.label(PartHint.stat_line(p), &"Hint"))
		var hint := PartHint.hint(cur, p)
		if not owned and not GameState.can_afford(p.cost):
			info.add_child(UiUtil.label(shortage_text(p.cost), &"Warn"))
		elif hint != "":
			info.add_child(UiUtil.label(hint))
		row.add_child(info)
		var b := UiUtil.button("Equipped" if cur.id == p.id else ("Equip" if owned else "Buy"), _buy_or_equip.bind(p.id, owned), 76)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = cur.id == p.id or (not owned and not GameState.can_afford(p.cost))
		row.add_child(b)
		_slot_list.add_child(row)


func _buy_or_equip(id: StringName, owned: bool) -> void:
	if not owned and not GameState.buy_part(id):
		return
	if owned:
		GameState.equip(id)
	SaveService.save_game()


# --- Common ---------------------------------------------------------------

func _refresh() -> void:
	_rp.text = str(GameState.rp)
	_iron.text = str(GameState.materials.get(&"iron", 0))
	_ice.text = str(GameState.materials.get(&"ice", 0))
	_bio.text = str(GameState.materials.get(&"bio", 0))
	var mx: float = GameState.ship_stats().shield_max
	_bar.max_value = mx
	_bar.value = GameState.shield
	_bar_text.text = "%d / %d" % [roundi(GameState.shield), roundi(mx)]
	var was_full := _slider.value >= _slider.max_value
	_slider.max_value = maxf(ceilf(mx - GameState.shield), 1.0)
	if was_full:
		_slider.value = _slider.max_value
	_update_repair()
	_refresh_build()


static func cost_text(cost: Dictionary) -> String:
	var out: Array[String] = []
	for k: String in cost:
		out.append("%d %s" % [cost[k], "RP" if k == "rp" else k])
	return ", ".join(out) if not out.is_empty() else "free"


func shortage_text(cost: Dictionary) -> String:
	var out: Array[String] = []
	for k: String in cost:
		var have: int = GameState.rp if k == "rp" else GameState.materials.get(StringName(k), 0)
		if have < cost[k]:
			out.append("%d more %s" % [cost[k] - have, "RP" if k == "rp" else k])
	return "Need " + " and ".join(out)


func _explore() -> void:
	Scenes.go(get_tree(), Scenes.PLANET)


func _launch() -> void:
	Scenes.go(get_tree(), Scenes.ROUTE_SELECT)


func _menu() -> void:
	SaveService.save_game()
	Scenes.go(get_tree(), Scenes.TITLE)


func _settings() -> void:
	var s := SETTINGS.instantiate()
	var ov := UiUtil.overlay(self, s)
	s.closed.connect(ov.queue_free)
