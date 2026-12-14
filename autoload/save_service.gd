extends Node
## Versioned JSON save with atomic write and one backup.

const VERSION := 1

var path := "user://save.json"
## Where state is read from / written to; set to GameState in _ready.
var state: Node
var _newer := false  ## last _read hit a save from a newer build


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
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		DirAccess.remove_absolute(tmp)
		return false
	# Only a readable main file becomes the backup; an empty/broken one (e.g. after power loss) must not replace a good .bak.
	if FileAccess.file_exists(path) and not _read(path).is_empty():
		DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	else:
		DirAccess.remove_absolute(path)
	if DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	return true


## Main file, then .bak. False (state untouched, nothing overwritten) if neither is usable.
func load_game() -> bool:
	for p in [path, path + ".bak"]:
		var d := _read(p)
		if _newer:
			return false
		if not d.is_empty() and state.from_dict(d):
			return true
	return false


func delete_save() -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		DirAccess.remove_absolute(p)


func _read(p: String) -> Dictionary:
	_newer = false
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var json := JSON.new()  # parse() reports errors by code, without engine log spam
	var data: Variant = json.data if json.parse(f.get_as_text()) == OK else null
	if data is Dictionary and data.get("state") is Dictionary:
		return migrate(data)
	return {}


## Upgrades an old save envelope; returns the state dict, or {} if it is from a newer build.
## Add per-version steps here.
func migrate(d: Dictionary) -> Dictionary:
	if int(d.get("version", 1)) > VERSION:
		_newer = true
		return {}
	return d.state
