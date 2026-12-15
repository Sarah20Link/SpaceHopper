class_name RouteData
extends Resource
## One flight route: hazards, spawn tables, length and reward range. Data only.

@export var id: StringName
@export var title := ""
@export var hazards := PackedStringArray()  ## labels for the route card
@export var duration := 100.0
## RP expected from shooting things (arrival bonus is added on top, from balance).
@export var rp_min := 0
@export var rp_max := 0
@export var asteroid_interval := 1.2
@export var asteroid_weights := PackedFloat32Array([0.5, 0.35, 0.15])  ## small, medium, large
@export var weaver_interval := 0.0  ## 0 = no weavers
@export var dark_matter := false
@export var dark_interval := 16.0
@export var dark_slow := 0.5        ## ship speed factor inside a patch
@export var dark_drain := 3.0       ## shield per second inside a patch

const DOCK_NAMES := {&"mars_dock": "Mars Colony", &"phobos_dock": "Phobos Relay"}
## Galaxy map: id -> name, pos (0..1 on the map), unlocked. Locked ones show as "???" until M4.
const DESTS := {
	&"mars_dock": {"name": "Mars Colony", "pos": Vector2(0.16, 0.62), "unlocked": true},
	&"phobos_dock": {"name": "Phobos Relay", "pos": Vector2(0.42, 0.3), "unlocked": true},
	&"ice_dock": {"name": "Ice moon", "pos": Vector2(0.66, 0.72), "unlocked": false},
	&"verdant_dock": {"name": "Verdant world", "pos": Vector2(0.86, 0.28), "unlocked": false},
}


## Known dock key or Mars; never a KeyError on DOCK_NAMES.
static func safe_dock(dock: Variant) -> StringName:
	return StringName(dock) if DOCK_NAMES.has(dock) else &"mars_dock"


## Valid destination different from `from`, else the other dock.
static func dest_for(from: Variant, to: Variant) -> StringName:
	var f := safe_dock(from)
	return StringName(to) if DOCK_NAMES.has(to) and StringName(to) != f else other_dock(f)


static func other_dock(dock: StringName) -> StringName:
	return &"phobos_dock" if dock == &"mars_dock" else &"mars_dock"


static func load_route(route_id: StringName) -> RouteData:
	return load("res://flight/routes/%s.tres" % route_id)
