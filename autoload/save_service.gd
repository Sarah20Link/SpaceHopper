extends Node
## Versioned JSON save with atomic write and one backup.

const VERSION := 1

var path := "user://save.json"
## Where state is read from / written to; set to GameState in _ready.
var state: Node


func _ready() -> void:
	state = get_node("/root/GameState")


func has_save() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


func save_game() -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version": VERSION, "state": state.to_dict()}))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(tmp, path) == OK


## Main file, then .bak. False (state untouched) if neither is usable.
func load_game() -> bool:
	for p in [path, path + ".bak"]:
		var d := _read(p)
		if not d.is_empty():
			state.from_dict(d)
			return true
	return false


func delete_save() -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		DirAccess.remove_absolute(p)


func _read(p: String) -> Dictionary:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var json := JSON.new()  # parse() reports errors by code, without engine log spam
	var data: Variant = json.data if json.parse(f.get_as_text()) == OK else null
	if data is Dictionary and data.get("state") is Dictionary:
		return migrate(data)
	return {}


## Upgrades an old save envelope; returns the state dict. Add per-version steps here.
func migrate(d: Dictionary) -> Dictionary:
	return d.state
