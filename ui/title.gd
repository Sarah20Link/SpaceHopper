extends Control
## Title screen: Continue / New Game / Settings.

const SETTINGS := preload("res://ui/settings.tscn")


func _ready() -> void:
	if SaveService.has_save():
		SaveService.load_game()  # so Settings edits never overwrite a save with blank state
	UiUtil.apply_settings()
	UiUtil.background(self, &"mars_sky")
	var box := UiUtil.safe_box(self)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	box.add_child(col)
	var title := UiUtil.label("SpaceHopper", &"Title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	col.add_child(Control.new())
	var has_save := SaveService.has_save()
	if has_save:
		_add(col, "Continue", _continue)
	_add(col, "New Game", _new_game_pressed if has_save else _start_new)
	_add(col, "Settings", _settings)


func _add(col: Container, text: String, cb: Callable) -> void:
	var b := UiUtil.button(text, cb, 140)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(b)


func _continue() -> void:
	if SaveService.load_game():
		Scenes.go(get_tree(), Scenes.DOCK)
	else:
		_load_failed()


func _load_failed() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(UiUtil.label("Your save could not be loaded", &"Heading"))
	var row := HBoxContainer.new()
	var ov := UiUtil.overlay(self, v)
	row.add_child(UiUtil.button("Retry", func() -> void:
		ov.queue_free()
		_continue(), 80))
	row.add_child(UiUtil.button("Start new game", func() -> void:
		ov.queue_free()
		_new_game_pressed(), 110))
	v.add_child(row)


func _new_game_pressed() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(UiUtil.label("Start a new game?", &"Heading"))
	v.add_child(UiUtil.label("Your saved game will be erased."))
	var row := HBoxContainer.new()
	var ov := UiUtil.overlay(self, v)
	row.add_child(UiUtil.button("Erase and start", _start_new, 110))
	row.add_child(UiUtil.button("Cancel", ov.queue_free, 80))
	v.add_child(row)


func _start_new() -> void:
	var keep: Dictionary = GameState.settings.duplicate()
	SaveService.delete_save()
	GameState.new_game()
	GameState.settings = keep
	Scenes.go(get_tree(), Scenes.INTRO)


func _settings() -> void:
	var s := SETTINGS.instantiate()
	var ov := UiUtil.overlay(self, s)
	s.closed.connect(ov.queue_free)
