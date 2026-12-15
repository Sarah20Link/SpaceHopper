class_name PlanetData
extends Resource
## Everything that makes one planet different. planet.gd builds the level from this; no per-planet code there.

const DOCK_PLANETS := {&"mars_dock": &"mars", &"ice_dock": &"kryo", &"verdant_dock": &"verdance"}

@export var id: StringName = &"mars"
@export var display_name := "Mars Outskirts"
@export var dock_id: StringName = &"mars_dock"
@export_file("*.txt") var map_path := ""
@export var tileset_id: StringName = &"tileset_mars"   ## Art manifest id (atlas_json holds the tile coords)
@export var backdrop: Array[StringName] = []            ## Art ids: sky (fixed), then parallax layers far -> near
@export var tint := Color.WHITE                         ## modulate for the parallax layers
@export var clear_color := Color("1a1020")
@export var material: StringName = &"iron"             ## iron | ice | bio; ore marker `o` gives it
@export var ability_id: StringName = &"thermal_plating" ## awarded by marker `M`
@export var module_art: StringName = &"module_thermal" ## Art id of that pickup
@export var ability_text := ""                          ## banner shown on pickup
@export var gates: Dictionary = {}                      ## map glyph -> ability id that opens it (e.g. "G": &"thermal_plating")
@export var boss: BossData
@export var boss_script: Script                         ## Boss or a subclass
@export var boss_name := ""
@export var enemies: Dictionary = {}                    ## glyph -> Script or PackedScene
@export var hazards: Dictionary = {}                    ## glyph -> Script or PackedScene


## Planet the given dock lands on, or null (Phobos, or art/data not written yet).
static func for_dock(dock: StringName) -> PlanetData:
	var pid: StringName = DOCK_PLANETS.get(dock, &"")
	var path := "res://planet/planets/%s.tres" % pid
	return load(path) if pid != &"" and ResourceLoader.exists(path) else null


## Script.new() or PackedScene.instantiate().
static func make(src: Variant) -> Node:
	return (src as PackedScene).instantiate() if src is PackedScene else (src as GDScript).new()
