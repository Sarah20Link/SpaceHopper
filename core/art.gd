class_name Art
extends RefCounted
## Asset lookup by manifest id. assets/custom/<same path> always wins over assets/generated/.
## Sheets are horizontal strips; frames/fps/pivot come from assets/manifest.json.

const MANIFEST := "res://assets/manifest.json"

static var _entries: Dictionary = {}


static func entry(id: StringName) -> Dictionary:
	if _entries.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		for e: Dictionary in data["assets"]:
			_entries[StringName(e["id"])] = e
	assert(_entries.has(id), "unknown asset id: %s" % id)
	return _entries.get(id, {})


static func path(id: StringName) -> String:
	var file: String = entry(id)["file"]
	var custom := "res://" + file.replace("assets/generated/", "assets/custom/")
	if ResourceLoader.exists(custom):
		return custom
	# Style-comparison build only (export feature tag "style_ac"): alternate art pack, same paths/sizes.
	if OS.has_feature("style_ac"):
		var alt := "res://" + file.replace("assets/generated/", "assets/style_ac/")
		if ResourceLoader.exists(alt):
			return alt
	return "res://" + file


static func texture(id: StringName) -> Texture2D:
	return load(path(id))


static func sfx(id: StringName) -> AudioStream:
	return load(path(id))


## One-shot SFX on `node`; frees itself when done. Volume is the Master bus (UiUtil.apply_settings).
static func play(node: Node, id: StringName) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = sfx(id)
	p.finished.connect(p.queue_free)
	node.add_child(p)
	p.play()


## anims: {anim_name: asset_id}. Loops by default; pass names in no_loop to play once.
static func frames(anims: Dictionary, no_loop: Array = []) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for anim: StringName in anims:
		var e := entry(anims[anim])
		var tex := texture(anims[anim])
		var size := Vector2(e["size"][0], e["size"][1])
		sf.add_animation(anim)
		sf.set_animation_speed(anim, maxf(float(e.get("fps", 0) if e.get("fps") != null else 0), 1.0))
		sf.set_animation_loop(anim, not no_loop.has(anim))
		for i in int(e["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(Vector2(i * size.x, 0), size)
			sf.add_frame(anim, at)
	return sf


## Ready-to-use sprite whose origin is the manifest pivot of the first anim.
static func sprite(anims: Dictionary, no_loop: Array = []) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames(anims, no_loop)
	s.centered = false
	var pivot: Array = entry(anims.values()[0])["pivot"]
	s.offset = -Vector2(pivot[0], pivot[1])
	s.animation = anims.keys()[0]
	s.play()
	return s
